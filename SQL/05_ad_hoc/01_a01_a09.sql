-- Aurora Bank | 07 | PostgreSQL 18 | Chỉ đọc. Chạy riêng từng khối A01–A09.
-- Dữ liệu đã kiểm tra từ 01/01/2022 đến hết 31/10/2024.
-- Chi = số tiền dương không ghi lỗi, gồm cả MCC 4829 như EDA.

-- A01 | Q5 | A01_errors.csv
-- Một dòng cho mỗi mã lỗi. Ba số toàn kỳ được lặp lại, chỉ đọc một lần.
WITH totals AS (
    SELECT COUNT(*) AS attempts,
           COUNT(*) FILTER (WHERE is_error) AS failed
    FROM public.transactions_data
),
codes AS (
    SELECT TRIM(e.code) AS error_code, COUNT(*) AS occurrences
    FROM public.transactions_data t
    CROSS JOIN STRING_TO_TABLE(t.errors, ',') AS e(code)
    WHERE t.is_error
    GROUP BY TRIM(e.code)
)
SELECT totals.attempts, totals.failed,
       ROUND(100.0 * totals.failed / NULLIF(totals.attempts, 0), 2) AS error_pct,
       codes.error_code, codes.occurrences
FROM totals CROSS JOIN codes
ORDER BY occurrences DESC, error_code;

-- A02 | Q6 | A02_top10.csv
-- Đổi cả hai mốc nếu chọn tháng khác. Khi bằng tiền, ưu tiên ID nhỏ hơn.
WITH top10 AS (
    SELECT client_id, COUNT(*) AS spend_count, SUM(amount) AS spending
    FROM public.transactions_data
    WHERE transaction_datetime >= DATE '2024-10-01'
      AND transaction_datetime <  DATE '2024-11-01'
      AND NOT is_error AND amount > 0
    GROUP BY client_id
    ORDER BY spending DESC, client_id
    LIMIT 10
)
SELECT ROW_NUMBER() OVER (ORDER BY s.spending DESC, s.client_id) AS position,
       s.client_id, u.gender, u.yearly_income, s.spend_count, s.spending
FROM top10 s
JOIN public.users_data u ON u.id = s.client_id
ORDER BY position;

-- A03 | Q7 | A03_mcc.csv
-- Gom theo mã trước để các mã trùng mô tả vẫn tách riêng.
WITH by_mcc AS (
    SELECT mcc, COUNT(*) AS spend_count, SUM(amount) AS spending
    FROM public.transactions_data
    WHERE NOT is_error AND amount > 0
    GROUP BY mcc
)
SELECT ROW_NUMBER() OVER (ORDER BY b.spending DESC, b.mcc) AS position,
       b.mcc, m.description, b.spend_count, b.spending
FROM by_mcc b
JOIN public.mcc_codes m ON m.mcc_id = b.mcc
ORDER BY b.spending DESC, b.mcc
LIMIT 10;

-- A04 | Q9 | A04_no_logs.csv
-- Ngày mở chỉ chính xác đến tháng. Loại tháng 10/2022 ở ranh giới.
SELECT c.id AS card_id, c.client_id, c.card_type, c.card_brand,
       c.acct_open_date, c.expires, c.credit_limit
FROM public.cards_data c
WHERE c.acct_open_date < DATE '2022-10-01'
  AND NOT EXISTS (
      SELECT 1
      FROM public.transactions_data t
      WHERE t.card_id = c.id
  )
ORDER BY c.client_id, c.id;

-- A05 | Q8 | A05_credit30.csv
-- 02/10 đến hết 31/10 = 30 ngày. Mỗi thẻ Credit đóng góp hạn mức một lần.
WITH per_card AS (
    SELECT card_id, SUM(amount) AS spending_30d
    FROM public.transactions_data
    WHERE transaction_datetime >= DATE '2024-10-02'
      AND transaction_datetime <  DATE '2024-11-01'
      AND NOT is_error AND amount > 0
    GROUP BY card_id
)
SELECT c.client_id, COUNT(*) AS credit_cards,
       SUM(c.credit_limit) AS recorded_limit,
       COUNT(*) FILTER (WHERE c.expires < DATE '2024-10-01') AS past_expiry_cards,
       COALESCE(SUM(p.spending_30d), 0) AS spending_30d,
       ROUND(100.0 * COALESCE(SUM(p.spending_30d), 0)
             / NULLIF(SUM(c.credit_limit), 0), 2) AS spending_pct
FROM public.cards_data c
LEFT JOIN per_card p ON p.card_id = c.id
WHERE c.card_type = 'Credit'
GROUP BY c.client_id
ORDER BY spending_pct DESC NULLS LAST, c.client_id;

-- A06 | Q10 | A06_states.csv
-- Trong bộ này mã 2 chữ in hoa là bang Mỹ hoặc DC. Chỉ đếm 50 bang.
-- Tính mọi lượt tại các bang, kể cả lỗi. Tổng tiền có dấu cùng phạm vi.
SELECT client_id, transaction_datetime::date AS transaction_day,
       COUNT(DISTINCT merchant_state) AS state_count,
       COUNT(*) AS attempts, SUM(amount) AS signed_amount
FROM public.transactions_data
WHERE merchant_state ~ '^[A-Z]{2}$' AND merchant_state <> 'DC'
GROUP BY client_id, transaction_datetime::date
HAVING COUNT(DISTINCT merchant_state) >= 3
ORDER BY state_count DESC, client_id, transaction_day;

-- A07 | Q11 | A07_monthly.csv
-- Lập đủ tháng cho 303 khách có log. Tính lũy kế trước khi lọc 24 tháng.
WITH customers AS (
    SELECT DISTINCT client_id FROM public.transactions_data
),
months AS (
    SELECT GENERATE_SERIES(TIMESTAMP '2022-01-01', TIMESTAMP '2024-10-01',
                           INTERVAL '1 month')::date AS month_start
),
monthly AS (
    SELECT client_id, DATE_TRUNC('month', transaction_datetime)::date AS month_start,
           COUNT(*) AS attempts,
           SUM(amount) FILTER (WHERE NOT is_error AND amount > 0) AS spending
    FROM public.transactions_data
    GROUP BY client_id, DATE_TRUNC('month', transaction_datetime)::date
),
history AS (
    SELECT c.client_id, m.month_start, COALESCE(s.attempts, 0) AS attempts,
           COALESCE(s.spending, 0) AS monthly_spending,
           SUM(COALESCE(s.spending, 0)) OVER (
               PARTITION BY c.client_id ORDER BY m.month_start
           ) AS cumulative_spending
    FROM customers c CROSS JOIN months m
    LEFT JOIN monthly s ON s.client_id = c.client_id AND s.month_start = m.month_start
)
SELECT * FROM history
WHERE month_start >= DATE '2022-11-01'
ORDER BY client_id, month_start;

-- A08 | Q12 | A08_gaps.csv
-- So chính xác 30 x 24 giờ. Chọn khoảng dài nhất, nếu bằng nhau lấy lần đầu.
WITH pairs AS (
    SELECT client_id, id, transaction_datetime AS next_at,
           LAG(transaction_datetime) OVER (
               PARTITION BY client_id ORDER BY transaction_datetime, id
           ) AS previous_at
    FROM public.transactions_data
)
SELECT DISTINCT ON (client_id) client_id, previous_at, next_at,
       ROUND(EXTRACT(EPOCH FROM (next_at - previous_at)) / 86400, 4) AS max_gap_days,
       next_at - previous_at > INTERVAL '30 days' AS over_30_days
FROM pairs
WHERE previous_at IS NOT NULL
ORDER BY client_id, next_at - previous_at DESC, next_at, id;

-- A09 | Q13 | A09_outliers.csv
-- So với P95 chưa làm tròn. Chỉ xuất các lượt vượt ngưỡng.
WITH spend AS (
    SELECT id, mcc, amount
    FROM public.transactions_data
    WHERE NOT is_error AND amount > 0
),
thresholds AS (
    SELECT mcc, COUNT(*) AS sample_size,
           PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY amount) AS median,
           PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY amount) AS p95
    FROM spend
    GROUP BY mcc
)
SELECT s.id AS transaction_id, s.mcc, s.amount, t.sample_size,
       t.median, t.p95, s.amount > t.p95 AS is_outlier
FROM spend s
JOIN thresholds t ON t.mcc = s.mcc
WHERE s.amount > t.p95
ORDER BY s.mcc, s.amount DESC, s.id;
