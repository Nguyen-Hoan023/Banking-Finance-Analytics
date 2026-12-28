-- Aurora Bank | 4.2 Cards Data Profiling | PostgreSQL
-- Mở trong Query Tool của aurora_bank. Chọn trọn từng câu SELECT hoặc WITH rồi nhấn F5.
-- C01–C11 chỉ đọc cards_data. C12–C15 đối chiếu bảng khác.
-- Kiểm tra C02 và C06 trước khi chạy các câu có ép kiểu. Không xuất số thẻ hoặc CVV.
-- Xem Documentation/04_2_cards_data_profiling.md để đọc kết quả.

-- C01 · Đếm thẻ và chủ thẻ
-- Xác định đơn vị quan sát. Một khách có thể sở hữu nhiều thẻ.
SELECT COUNT(*) AS cards,
       COUNT(DISTINCT client_id) AS owners,
       COUNT(*) - COUNT(DISTINCT card_number) AS missing_or_repeated_numbers
FROM public.cards_data;
-- 6.146 mã thẻ, 2.000 chủ thẻ, 0 dòng dư do số thẻ NULL hoặc trùng.

-- C02 · Phát hiện hồ sơ thiếu thông tin
-- Thiếu tháng mở hoặc tháng hết hạn ảnh hưởng đánh giá vòng đời. Thiếu hạn mức ảnh hưởng mẫu số Q8.
SELECT COUNT(*) - COUNT(client_id) AS missing_owner,
       COUNT(*) - COUNT(NULLIF(TRIM(card_type), '')) AS missing_type,
       COUNT(*) - COUNT(NULLIF(TRIM(card_brand), '')) AS missing_brand,
       COUNT(*) - COUNT(NULLIF(TRIM(card_number), '')) AS missing_number,
       COUNT(*) - COUNT(NULLIF(TRIM(cvv), '')) AS missing_cvv,
       COUNT(*) - COUNT(has_chip) AS missing_chip,
       COUNT(*) - COUNT(num_cards_issued) AS missing_issued,
       COUNT(*) - COUNT(NULLIF(TRIM(credit_limit), '')) AS missing_limit,
       COUNT(*) - COUNT(NULLIF(TRIM(acct_open_date), '')) AS missing_open,
       COUNT(*) - COUNT(NULLIF(TRIM(expires), '')) AS missing_expiry,
       COUNT(*) - COUNT(year_pin_last_changed) AS missing_pin_year
FROM public.cards_data;
-- Cả 11 bộ đếm bằng 0. Kiểm tra này bao gồm NULL và chuỗi rỗng sau khi bỏ dấu cách thông thường.

-- C03 · Đối chiếu loại thẻ, số chủ thẻ và chip
-- Xác định tập thẻ Credit cho phân tích hạn mức. Phân biệt thẻ có chip với giao dịch dùng chip.
SELECT card_type,
       COUNT(*) AS cards,
       COUNT(DISTINCT client_id) AS owners,
       COUNT(*) FILTER (WHERE has_chip) AS with_chip,
       COUNT(*) FILTER (WHERE NOT has_chip) AS without_chip
FROM public.cards_data
GROUP BY card_type
ORDER BY cards DESC;
-- Debit 3.511 thẻ, Credit 2.057, Debit (Prepaid) 578. Tổng 5.500 thẻ có chip, 646 thẻ không có chip. Có 1.313 người sở hữu Credit.

-- C04 · Đối chiếu cơ cấu thương hiệu cho Q4
-- Đội đối tác cần số thẻ của từng thương hiệu và tỷ trọng trên danh mục. Kiểm tra nhãn lạ hoặc nhãn bị tách nhóm.
SELECT card_brand, COUNT(*) AS cards,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_cards
FROM public.cards_data
GROUP BY card_brand
ORDER BY cards DESC;
-- Mastercard 3.209 (52,21%), Visa 2.326 (37,85%), Amex 402 (6,54%), Discover 209 (3,40%).

-- C05 · Hiểu trường num_cards_issued
-- Dictionary mô tả số thẻ đã phát hành cho cùng tài khoản. Có thể sử dụng trường này để tính số thẻ sở hữu không?
SELECT num_cards_issued,
       COUNT(*) AS card_rows,
       SUM(num_cards_issued) AS sum_issued
FROM public.cards_data
GROUP BY num_cards_issued
ORDER BY num_cards_issued;
-- Các mức 1, 2 và 3 có lần lượt 3.114, 2.972 và 60 mã thẻ. Tổng cột card_rows là 6.146, tổng cột sum_issued là 9.238.

-- C06 · Kiểm tra chuỗi tiền và tháng trước khi chuyển kiểu
-- Các trường này đang là TEXT. Ép kiểu khi chuỗi sai có thể làm truy vấn dừng hoặc cho kết quả khác mong muốn.
SELECT COUNT(*) FILTER (WHERE credit_limit !~ '^[$][0-9]+$') AS bad_limit,
       COUNT(*) FILTER (WHERE acct_open_date !~
         '^(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)-[0-9]{2}$') AS bad_open,
       COUNT(*) FILTER (WHERE expires !~
         '^(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)-[0-9]{2}$') AS bad_expiry
FROM public.cards_data;
-- Ba kết quả đều bằng 0 trên bản CSV hiện tại.

-- C07 · Kiểm tra hạn mức theo loại thẻ
-- Kiểm xem sản phẩm nào có hạn mức và 0 nằm ở nhóm nào. Cột có tên credit_limit nhưng các loại Debit cũng chứa giá trị.
SELECT card_type, COUNT(*) AS cards,
       MIN(SUBSTR(credit_limit, 2)::numeric) AS min_limit,
       MAX(SUBSTR(credit_limit, 2)::numeric) AS max_limit,
       COUNT(*) FILTER (WHERE SUBSTR(credit_limit, 2)::numeric = 0) AS zero_limit
FROM public.cards_data
GROUP BY card_type
ORDER BY card_type;
-- Cả ba nhóm đều có giá trị 0. Credit có 26 thẻ hạn mức 0, Debit có 3 và Debit (Prepaid) có 2. Mức lớn nhất lần lượt là 98.100, 151.223 và 145.

-- C08 · Từ 26 thẻ hạn mức 0 đến số khách bị ảnh hưởng
-- Q8 cần tỷ số theo khách hàng. Một khách có thể có một thẻ hạn mức 0 và một thẻ khác hạn mức dương.
WITH per_customer AS (
    SELECT client_id,
           MIN(SUBSTR(credit_limit, 2)::numeric) AS smallest_limit,
           SUM(SUBSTR(credit_limit, 2)::numeric) AS total_limit
    FROM public.cards_data
    WHERE card_type = 'Credit'
    GROUP BY client_id
)
SELECT COUNT(*) AS credit_owners,
       COUNT(*) FILTER (WHERE smallest_limit = 0) AS any_zero,
       COUNT(*) FILTER (WHERE total_limit = 0) AS total_zero
FROM per_customer;
-- 1.313 chủ thẻ Credit. 25 người có ít nhất một hạn mức 0, trong đó 12 người có tổng bằng 0. Còn 13 người có cả hạn mức 0 và hạn mức dương.

-- C09 · Đọc thời gian mở tài khoản và hạn thẻ
-- Kiểm mốc thời gian trước khi áp dụng tiêu chí thẻ mở trên hai năm ở Q9.
SELECT MIN(TO_DATE(acct_open_date, 'Mon-YY')) AS first_open,
       MAX(TO_DATE(acct_open_date, 'Mon-YY')) AS last_open,
       MIN(TO_DATE(expires, 'Mon-YY')) AS first_expiry,
       MAX(TO_DATE(expires, 'Mon-YY')) AS last_expiry
FROM public.cards_data;
-- Tháng mở từ 01/1991 tới 02/2020, tháng hết hạn từ 07/1997 tới 12/2024.

-- C10 · So tháng mở với tháng hết hạn
-- Phân biệt một cặp ngày mâu thuẫn về thứ tự với thẻ có hạn ghi nhận trước tháng báo cáo.
WITH dates AS (
    SELECT TO_DATE(acct_open_date, 'Mon-YY') AS opened,
           TO_DATE(expires, 'Mon-YY') AS expiry
    FROM public.cards_data
)
SELECT COUNT(*) FILTER (WHERE expiry < opened) AS before_open,
       COUNT(*) FILTER (WHERE expiry = opened) AS same_month,
       COUNT(*) FILTER (WHERE expiry < DATE '2024-10-01') AS before_oct24,
       COUNT(*) FILTER (WHERE expiry = DATE '2024-10-01') AS in_oct24,
       COUNT(*) FILTER (WHERE expiry > DATE '2024-10-01') AS after_oct24
FROM dates;
-- 0 thẻ hết hạn trước tháng mở, 248 thẻ mở và hết hạn cùng tháng. Có 5.902 thẻ ghi hạn trước tháng 10/2024, 93 trong tháng và 151 sau tháng. Ba nhóm cuối cộng bằng 6.146.

-- C11 · Kiểm tra năm đổi PIN
-- Trước khi phân tích lỗi Bad PIN theo thời gian đổi PIN, cần biết trường này có được cập nhật trong giai đoạn giao dịch không.
SELECT MIN(year_pin_last_changed) AS first_pin_year,
       MAX(year_pin_last_changed) AS last_pin_year,
       COUNT(*) FILTER (WHERE year_pin_last_changed <
           EXTRACT(YEAR FROM TO_DATE(acct_open_date, 'Mon-YY'))) AS before_open,
       COUNT(*) FILTER (WHERE year_pin_last_changed >
           EXTRACT(YEAR FROM TO_DATE(expires, 'Mon-YY'))) AS after_expiry
FROM public.cards_data;
-- Năm đổi PIN từ 2002 đến 2020. Không có năm đổi trước năm mở. Có 268 mã thẻ có năm đổi PIN sau năm hết hạn ghi nhận.

-- C12 · Kiểm tra số thẻ của từng khách từ bước 4.1
-- Xác nhận quy ước đã chốt ở 4.1 rằng num_credit_cards đại diện cho tổng số thẻ mọi loại. So tổng toàn ngân hàng chưa đủ vì sai lệch có thể bù trừ.
WITH owned AS (
    SELECT client_id, COUNT(*) AS total_cards
    FROM public.cards_data
    GROUP BY client_id
)
SELECT COUNT(*) AS customers,
       COUNT(*) FILTER (WHERE o.total_cards IS NULL) AS no_card_record,
       COUNT(*) FILTER (WHERE u.num_credit_cards IS DISTINCT FROM
                        COALESCE(o.total_cards, 0)) AS mismatches
FROM public.users_data u
LEFT JOIN owned o ON o.client_id = u.id;
-- 2.000 khách, 0 khách thiếu bản ghi thẻ, 0 khách lệch số lượng.

-- C13 · Phân biệt thẻ thiếu log với chủ thẻ thiếu log
-- Q9 dễ nhầm thiếu lịch sử với việc khách mở thẻ rồi bỏ. Cần biết khách có xuất hiện với một thẻ khác hay không.
WITH seen AS (
    SELECT DISTINCT card_id, client_id
    FROM public.transactions_data
), owners AS (
    SELECT DISTINCT client_id FROM seen
)
SELECT COUNT(*) FILTER (WHERE s.card_id IS NOT NULL) AS with_log,
       COUNT(*) FILTER (WHERE o.client_id IS NULL) AS owner_unseen,
       COUNT(*) FILTER (WHERE s.card_id IS NULL
                        AND o.client_id IS NOT NULL) AS other_card_only,
       COUNT(*) FILTER (WHERE s.card_id IS NULL AND o.client_id IS NOT NULL
            AND TO_DATE(c.expires, 'Mon-YY') < DATE '2024-10-01') AS expired_in_other
FROM public.cards_data c
LEFT JOIN seen s ON s.card_id = c.id AND s.client_id = c.client_id
LEFT JOIN owners o ON o.client_id = c.client_id;
-- 896 thẻ có log. 5.006 thẻ thuộc khách không có log. 244 thẻ không thấy log nhưng chủ có giao dịch bằng thẻ khác, trong đó 239 thẻ ghi hạn trước 10/2024. Kiểm tổng 896 + 5.006 + 244 = 6.146.

-- C14 · Đối chiếu tháng giao dịch, khả năng dùng chip và hạn mức
-- Đây là phép thử quan trọng nhất trước khi áp dụng điều kiện hiệu lực của thẻ. Nếu loại mọi giao dịch sau hạn thì báo cáo chi tiêu có thể thay đổi mạnh.
WITH checks AS (
    SELECT c.id, t.use_chip, c.has_chip, c.card_type,
           SUBSTR(c.credit_limit, 2)::numeric AS lim,
           DATE_TRUNC('month', TO_DATE(SPLIT_PART(t."date", ' ', 1), 'MM/DD/YY'))::date AS tx_month,
           TO_DATE(c.acct_open_date, 'Mon-YY') AS opened,
           TO_DATE(c.expires, 'Mon-YY') AS expiry
    FROM public.transactions_data t
    JOIN public.cards_data c ON c.id = t.card_id AND c.client_id = t.client_id
)
SELECT COUNT(*) AS attempts,
       COUNT(*) FILTER (WHERE tx_month < opened) AS before_open,
       COUNT(*) FILTER (WHERE tx_month > expiry) AS after_expiry,
       COUNT(DISTINCT id) FILTER (WHERE tx_month > expiry) AS cards_after_expiry,
       COUNT(*) FILTER (WHERE NOT has_chip AND use_chip = 'Chip Transaction') AS chip_conflict,
       COUNT(*) FILTER (WHERE card_type = 'Credit' AND lim = 0) AS zero_limit_attempts,
       COUNT(DISTINCT id) FILTER (WHERE card_type = 'Credit' AND lim = 0) AS zero_limit_cards
FROM checks;
-- 157.224 lượt sau ghép. Không có lượt trước tháng mở. Có 106.870 lượt trên 854 thẻ sau tháng hết hạn. Không có Chip Transaction trên thẻ ghi không có chip. Có 432 lượt trên 3 thẻ Credit với hạn mức ghi nhận bằng 0.

-- C15 · Kiểm tra lại 4 khách điểm tốt chưa thấy chi Credit
-- Kiểm tra giả thuyết Marketing về nhóm điểm tốt sở hữu Credit nhưng chưa thấy chi qua Credit. Ngưỡng 740 là tiêu chí thử từ bước 4.1.
WITH activity AS (
    SELECT t.client_id,
           COUNT(*) FILTER (WHERE c.card_type = 'Credit'
                             AND t.amount > 0
                             AND NULLIF(TRIM(t.errors), '') IS NULL) AS credit_spends
    FROM public.transactions_data t
    JOIN public.cards_data c ON c.id = t.card_id
    GROUP BY t.client_id
)
SELECT COUNT(DISTINCT u.id) AS customers,
       COUNT(*) AS credit_cards,
       COUNT(*) FILTER (WHERE TO_DATE(c.expires, 'Mon-YY')
                         < DATE '2024-10-01') AS expiry_before_oct24
FROM public.users_data u
JOIN activity a ON a.client_id = u.id
JOIN public.cards_data c ON c.client_id = u.id
WHERE u.credit_score >= 740
  AND c.card_type = 'Credit'
  AND a.credit_spends = 0;
-- 4 khách có 6 thẻ Credit. Cả 6 có tháng hết hạn ghi nhận trước 10/2024.
