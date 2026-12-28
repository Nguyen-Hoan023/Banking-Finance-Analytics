-- 08.2F | Chỉ đọc. Chạy trong một tab mới sau COMMIT.
-- expected là mốc cố định của bản 01/2022–10/2024. Khi có kỳ mới, đối soát lại.
WITH customers AS (
    SELECT COUNT(*) AS rows_n, COUNT(DISTINCT client_id) AS ids,
           SUM(yearly_income) AS income, SUM(total_debt) AS debt
    FROM public.dim_customer
),
cards AS (
    SELECT COUNT(*) AS rows_n, COUNT(DISTINCT c.card_id) AS ids,
           COUNT(*) FILTER (WHERE u.client_id IS NULL) AS missing_owner,
           SUM(c.credit_limit) AS all_limits
    FROM public.dim_card c
    LEFT JOIN public.dim_customer u ON u.client_id = c.client_id
),
categories AS (
    SELECT COUNT(*) AS rows_n, COUNT(DISTINCT mcc_id) AS ids,
           COUNT(DISTINCT mcc_label) AS labels
    FROM public.dim_mcc
),
calendar AS (
    SELECT COUNT(*) AS days_n, COUNT(DISTINCT date) AS unique_days,
           MAX(date) - MIN(date) + 1 - COUNT(DISTINCT date) AS missing_days,
           COUNT(*) FILTER (WHERE date = DATE '2024-02-29') AS leap_day,
           COUNT(DISTINCT year_month) AS calendar_months,
           (MIN(date) = DATE '2022-01-01' AND MAX(date) = DATE '2024-12-31')::int AS full_years
    FROM public.dim_date
),
facts AS (
    SELECT COUNT(*) AS rows_n, COUNT(DISTINCT transaction_id) AS ids,
           COUNT(DISTINCT client_id) AS clients, COUNT(DISTINCT card_id) AS cards,
           COUNT(*) FILTER (WHERE is_error) AS errors_n,
           COUNT(*) FILTER (WHERE is_bad_pin) AS pin_n,
           COUNT(*) FILTER (WHERE transaction_date IS NULL
               OR transaction_date IS DISTINCT FROM transaction_datetime::date
               OR transaction_date NOT BETWEEN DATE '2022-01-01' AND DATE '2024-10-31') AS bad_dates,
           COUNT(DISTINCT date_trunc('month', transaction_datetime)) AS months_n,
           SUM(amount) FILTER (WHERE NOT is_error AND amount > 0) AS gross,
           SUM(amount) FILTER (WHERE NOT is_error) AS net,
           SUM(amount) FILTER (WHERE NOT is_error AND amount > 0
               AND transaction_date >= DATE '2024-10-01'
               AND transaction_date < DATE '2024-11-01') AS oct_spend
    FROM public.fact_transaction
),
links AS (
    -- Kiểm tra 4 quan hệ độc lập như Power BI. Kiểm tra thêm chủ thẻ.
    SELECT COUNT(*) AS rows_n,
           COUNT(*) FILTER (WHERE u.client_id IS NULL) AS missing_customer,
           COUNT(*) FILTER (WHERE c.card_id IS NULL OR c.client_id IS DISTINCT FROM f.client_id) AS bad_card,
           COUNT(*) FILTER (WHERE m.mcc_id IS NULL) AS missing_mcc,
           COUNT(*) FILTER (WHERE d.date IS NULL) AS missing_date,
           SUM(f.amount) AS signed_total,
           SUM(f.amount) FILTER (WHERE NOT f.is_error AND f.amount > 0
                                AND NOT m.is_money_transfer) AS purchases
    FROM public.fact_transaction f
    LEFT JOIN public.dim_customer u ON u.client_id = f.client_id
    LEFT JOIN public.dim_card c ON c.card_id = f.card_id
    LEFT JOIN public.dim_mcc m ON m.mcc_id = f.mcc
    LEFT JOIN public.dim_date d ON d.date = f.transaction_date
),
fields AS (
    SELECT COUNT(*) AS columns_n,
           COUNT(*) FILTER (WHERE column_name IN
               ('card_number','cvv','address','latitude','longitude')) AS sensitive
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name IN ('dim_customer','dim_card','dim_mcc','fact_transaction','dim_date')
)
-- Mỗi CTE trên trả 1 dòng. VALUES biến các số tổng hợp thành danh sách kiểm tra.
SELECT v.test, v.expected, v.actual,
       CASE WHEN v.actual = v.expected THEN 'PASS' ELSE 'CHECK' END AS status
FROM customers u CROSS JOIN cards c CROSS JOIN categories m
CROSS JOIN facts f CROSS JOIN links j CROSS JOIN fields s CROSS JOIN calendar d
CROSS JOIN LATERAL (VALUES
    ('00 Đúng database', 1, (current_database() = 'aurora_bank')::int),
    ('01 Số cột 5 view', 44, s.columns_n),
    ('02 Cột nhạy cảm bị đưa vào view', 0, s.sensitive),
    ('C01 Số thẻ', 6146, c.rows_n),
    ('C02 Mã thẻ duy nhất', 6146, c.ids),
    ('C03 Thẻ thiếu chủ', 0, c.missing_owner),
    ('C04 Hạn mức mọi loại thẻ', 88179698, c.all_limits),
    ('D01 Số ngày lịch', 1096, d.days_n),
    ('D02 Ngày duy nhất', 1096, d.unique_days),
    ('D03 Ngày bị thiếu giữa hai mốc', 0, d.missing_days),
    ('D04 Có ngày 29/02/2024', 1, d.leap_day),
    ('D05 Số tháng lịch', 36, d.calendar_months),
    ('D06 Đủ năm 2022 đến hết 2024', 1, d.full_years),
    ('F01 Số lượt', 157224, f.rows_n),
    ('F02 ID giao dịch duy nhất', 157224, f.ids),
    ('F03 Khách có log', 303, f.clients),
    ('F04 Thẻ có log', 896, f.cards),
    ('F05 Lượt lỗi', 2738, f.errors_n),
    ('F06 Bad PIN', 395, f.pin_n),
    ('F07 Ngày thiếu, lệch hoặc ngoài kỳ', 0, f.bad_dates),
    ('F08 Tháng có log', 34, f.months_n),
    ('F09 Chi dương không lỗi', 7533887.55, f.gross),
    ('F10 Chi ròng không lỗi', 6706704.55, f.net),
    ('F11 Chi dương không lỗi tháng 10/2024', 230124.77, f.oct_spend),
    ('J01 Số lượt sau JOIN', 157224, j.rows_n),
    ('J02 Thiếu khách', 0, j.missing_customer),
    ('J03 Thiếu thẻ hoặc sai chủ', 0, j.bad_card),
    ('J04 Thiếu MCC', 0, j.missing_mcc),
    ('J05 Tổng có dấu kể cả lỗi sau JOIN', 6874483.49, j.signed_total),
    ('J06 Chi dương không lỗi bỏ chuyển tiền', 6958147.55, j.purchases),
    ('J07 Lượt không khớp lịch', 0, j.missing_date),
    ('M01 Số MCC', 109, m.rows_n),
    ('M02 Mã duy nhất', 109, m.ids),
    ('M03 Nhãn duy nhất', 109, m.labels),
    ('U01 Số hồ sơ', 2000, u.rows_n),
    ('U02 Mã khách duy nhất', 2000, u.ids),
    ('U03 Tổng thu nhập năm', 91431764, u.income),
    ('U04 Tổng nợ', 127419388, u.debt)
) AS v(test, expected, actual)
ORDER BY v.test;
