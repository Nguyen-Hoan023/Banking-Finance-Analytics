-- Aurora Bank | Kiểm tra trước khi làm sạch, PostgreSQL 16+
-- Chạy trên 4 bảng theo 01_database_setup/01_create_tables.sql hoặc bảng nguồn dạng text.
-- Khi có ràng buộc khóa, các kiểm tra 01–02 chỉ phản ánh dữ liệu được chấp nhận.
-- Không cần số thẻ, CVV, địa chỉ, tọa độ. Không chỉnh sửa dữ liệu.
-- Ngày nguồn M/D/YY HH:MI. Xem kết quả 01–04 trước khi diễn giải phần sau.
-- Nếu có trường không đọc được hoặc khóa lỗi, dừng diễn giải KPI và điều tra.
BEGIN READ ONLY;
SET LOCAL DateStyle = 'ISO, MDY';

-- 01. Số dòng, khóa thiếu và dư do trùng khóa. Không tự xóa bản ghi.
WITH keys AS (
    SELECT 'users' AS src, nullif(trim(id::text), '') AS k FROM users_data
    UNION ALL SELECT 'cards', nullif(trim(id::text), '') FROM cards_data
    UNION ALL SELECT 'transactions', nullif(trim(id::text), '') FROM transactions_data
    UNION ALL SELECT 'mcc', nullif(trim(mcc_id::text), '') FROM mcc_codes
)
SELECT src, count(*) AS n_rows, count(*) - count(k) AS missing_key,
       count(k) - count(DISTINCT k) AS excess_keys
FROM keys GROUP BY src ORDER BY src;

-- 02. Quan hệ. Kiểm tra chủ thẻ trùng khớp với khách của từng giao dịch.
SELECT count(*) FILTER (WHERE u.id IS NULL) AS missing_user,
       count(*) FILTER (WHERE c.id IS NULL) AS missing_card,
       count(*) FILTER (WHERE m.mcc_id IS NULL) AS missing_mcc,
       count(*) FILTER (WHERE c.id IS NOT NULL AND c.client_id IS DISTINCT FROM t.client_id) AS wrong_owner,
       (SELECT count(*) FROM cards_data x LEFT JOIN users_data y ON x.client_id=y.id
        WHERE y.id IS NULL) AS orphan_cards
FROM transactions_data t
LEFT JOIN users_data u ON t.client_id=u.id
LEFT JOIN cards_data c ON t.card_id=c.id
LEFT JOIN mcc_codes m ON t.mcc=m.mcc_id;

-- 03. Kiểu và miền. Không đổi ô khuyết thành số 0.
SELECT count(*) FILTER (WHERE pg_input_is_valid("date", 'timestamp') IS NOT TRUE) AS bad_time,
       count(*) FILTER (WHERE amount IS NULL OR trim(amount::text) !~ '^[+-]?[0-9]+([.][0-9]+)?$') AS bad_amount,
       count(*) FILTER (WHERE use_chip IS NULL OR use_chip NOT IN
       ('Swipe Transaction','Chip Transaction','Online Transaction')) AS unknown_channel,
       count(*) FILTER (WHERE nullif(trim(merchant_state),'') IS NULL) AS missing_state,
       count(*) FILTER (WHERE upper(trim(merchant_city))='ONLINE'
                         AND use_chip IS DISTINCT FROM 'Online Transaction') AS online_channel_conflict
FROM transactions_data;

-- 04. Kiểm tra tất cả tháng/năm giả định, hạn mức và điểm.
WITH card_fields AS (
    SELECT *, '^(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)-[0-9]{2}$' AS fmt
    FROM cards_data
)
SELECT count(*) FILTER (WHERE expires IS NULL OR expires !~ fmt) AS bad_expiry,
       count(*) FILTER (WHERE acct_open_date IS NULL OR acct_open_date !~ fmt) AS bad_open,
       count(*) FILTER (WHERE card_type='Credit' AND
          (credit_limit IS NULL OR trim(credit_limit) !~ '^[$]?[0-9]+([.][0-9]+)?$')) AS bad_credit_limit,
       count(*) FILTER (WHERE card_type='Credit' AND trim(credit_limit) ~ '^[$]?0+([.]0+)?$') AS credit_zero_limit,
       (SELECT count(*) FROM users_data WHERE CASE WHEN credit_score::text ~ '^[0-9]{3}$'
         THEN credit_score::int NOT BETWEEN 300 AND 850 ELSE true END) AS bad_score
FROM card_fields;

-- 05. Có phải num_credit_cards là số thẻ Credit? So hai giả thuyết.
WITH c AS (
    SELECT client_id, count(*) AS all_cards,
           count(*) FILTER (WHERE card_type='Credit') AS credit_only
    FROM cards_data GROUP BY client_id
)
SELECT count(*) AS profiles,
       count(*) FILTER (WHERE u.num_credit_cards::int=coalesce(c.all_cards,0)) AS matches_all,
       count(*) FILTER (WHERE u.num_credit_cards::int=coalesce(c.credit_only,0)) AS matches_credit
FROM users_data u LEFT JOIN c ON u.id=c.client_id;

-- 06. Vùng ID được quan sát. Đây là phép thử phạm vi trích xuất, không phải phân khúc.
WITH seen AS (SELECT DISTINCT client_id FROM transactions_data)
SELECT (u.id::int/500)*500 AS first_id, count(*) AS profiles, count(s.client_id) AS with_log
FROM users_data u LEFT JOIN seen s ON u.id=s.client_id GROUP BY 1 ORDER BY 1;

-- 07. Phủ theo tháng, kể cả tháng trống giữa hai đầu kỳ.
WITH t AS (
    SELECT "date"::timestamp AS ts, client_id, card_id FROM transactions_data
), months AS (
    SELECT generate_series(date_trunc('month',min(ts)),date_trunc('month',max(ts)),interval '1 month') AS m
    FROM t
)
SELECT m::date AS month_start, count(ts) AS attempts, count(DISTINCT ts::date) AS days_seen,
       count(DISTINCT client_id) AS users_seen, count(DISTINCT card_id) AS cards_seen
FROM months LEFT JOIN t ON date_trunc('month',ts)=m GROUP BY m ORDER BY m;

-- 08. Phân loại đủ mọi mã thẻ. Lấy cuối tháng 10/2024 làm mốc phân tích.
-- Nguồn hiện tại có năm 91–99 và 00–24. Kiểm tra lại quy tắc YY khi thay tệp.
WITH params AS (SELECT DATE '2024-10-31' AS as_of),
tx AS (
    SELECT card_id, client_id, "date"::timestamp::date AS day_tx, amount::numeric AS amt,
           nullif(trim(errors),'') IS NOT NULL AS failed
    FROM transactions_data, params WHERE "date"::timestamp::date <= as_of
), owners AS (SELECT DISTINCT client_id FROM tx),
by_card AS (
    SELECT card_id, count(*) AS attempts, bool_and(failed) AS only_errors,
           max(day_tx) FILTER (WHERE NOT failed AND amt>0) AS last_spend
    FROM tx GROUP BY card_id
), classified AS (
    SELECT c.client_id, to_date(c.expires,'Mon-YY') AS expiry_month,
           to_date(c.acct_open_date,'Mon-YY') AS opened_month, p.as_of,
           CASE WHEN b.attempts IS NULL AND o.client_id IS NULL THEN 'A_owner_unseen'
                WHEN b.attempts IS NULL THEN 'B_other_card_seen'
                WHEN b.only_errors THEN 'C_errors_only'
                WHEN b.last_spend IS NULL THEN 'D_no_positive_spend'
                WHEN b.last_spend < p.as_of-29 THEN 'E_no_spend_last_30d'
                ELSE 'F_spend_last_30d' END AS segment
    FROM cards_data c CROSS JOIN params p
    LEFT JOIN by_card b ON c.id=b.card_id
    LEFT JOIN owners o ON c.client_id=o.client_id
)
SELECT segment, count(*) AS cards, count(DISTINCT client_id) AS owners_in_group,
       count(*) FILTER (WHERE expiry_month < date_trunc('month',as_of)) AS expired_before_cutoff_month,
       count(*) FILTER (WHERE opened_month < date_trunc('month',as_of)-interval '2 years') AS opened_over_2y
FROM classified GROUP BY segment ORDER BY segment;

-- 09. Đo ảnh hưởng nếu loại thẻ theo hạn. Chỉ so sánh theo tháng.
WITH t AS (
    SELECT date_trunc('month',t."date"::timestamp) AS m, to_date(c.expires,'Mon-YY') AS expiry,
           to_date(c.acct_open_date,'Mon-YY') AS opened, t.card_id, t.amount::numeric AS amt,
           nullif(trim(t.errors),'') IS NULL AS no_error
    FROM transactions_data t JOIN cards_data c ON t.card_id=c.id
)
SELECT CASE WHEN m<opened THEN 'before_open' WHEN m>expiry THEN 'after_expiry'
            ELSE 'within_months' END AS timing,
       count(*) AS attempts, count(DISTINCT card_id) AS cards,
       sum(amt) FILTER (WHERE amt>0 AND no_error) AS gross_spend
FROM t GROUP BY 1 ORDER BY 1;

-- 10. Dương, âm, 0 và trạng thái lỗi. Đối soát trước khi lập KPI.
WITH x AS (
    SELECT amount::numeric AS amt, nullif(trim(errors),'') IS NOT NULL AS failed
    FROM transactions_data
)
SELECT failed, sign(amt) AS amount_sign, count(*) AS attempts, sum(amt) AS amount_sum
FROM x GROUP BY 1,2 ORDER BY 1,2;

-- 11. Tổng lỗi ở cấp lượt. Có thể có nhiều mã trên một lượt.
SELECT count(*) AS attempts, count(nullif(trim(errors),'')) AS error_attempts,
       round(100.0*count(nullif(trim(errors),''))/nullif(count(*),0),3) AS error_pct,
       count(*) FILTER (WHERE errors LIKE '%,%') AS multi_code_attempts
FROM transactions_data;

-- 12. Đếm từng mã, không cộng tiền từ kết quả tách này.
WITH codes AS (
    SELECT DISTINCT t.id, t.client_id, t.card_id, trim(code) AS error_code
    FROM transactions_data t CROSS JOIN LATERAL
         unnest(string_to_array(t.errors,',')) AS x(code)
    WHERE nullif(trim(code),'') IS NOT NULL
)
SELECT error_code, count(*) AS attempts, count(DISTINCT client_id) AS customers,
       count(DISTINCT card_id) AS cards
FROM codes GROUP BY error_code ORDER BY attempts DESC;

-- 13. Tỷ lệ Bad PIN trên mọi lượt của từng kênh. Không có cờ yêu cầu PIN.
WITH x AS (
    SELECT use_chip, coalesce(errors,'') ~ '(^|,)[[:space:]]*Bad PIN[[:space:]]*(,|$)' AS pin_error
    FROM transactions_data
)
SELECT use_chip, count(*) AS attempts, count(*) FILTER (WHERE pin_error) AS pin_attempts,
       round(100.0*count(*) FILTER (WHERE pin_error)/nullif(count(*),0),3) AS pin_pct_all_attempts
FROM x GROUP BY use_chip ORDER BY use_chip;

-- 14. Lặp lỗi PIN trong suốt kỳ, không mặc định là các lần thử liên tiếp.
WITH per_card AS (
    SELECT card_id, count(*) AS pin_attempts FROM transactions_data
    WHERE errors ~ '(^|,)[[:space:]]*Bad PIN[[:space:]]*(,|$)' GROUP BY card_id
)
SELECT pin_attempts, count(*) AS cards FROM per_card GROUP BY 1 ORDER BY 1;

COMMIT;
