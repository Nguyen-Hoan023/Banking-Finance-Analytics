-- Đối chiếu bổ sung cho báo cáo 07. Không thay đổi A01–A09.
-- A06: Trong mỗi cặp khách–ngày đã cảnh báo, một thẻ đi qua tối đa bao nhiêu bang?
WITH states AS (
    SELECT client_id, transaction_datetime::date AS day_key, card_id, merchant_state
    FROM public.transactions_data
    WHERE merchant_state ~ '^[A-Z]{2}$' AND merchant_state <> 'DC'
),
alerts AS (
    SELECT client_id, day_key FROM states
    GROUP BY client_id, day_key HAVING COUNT(DISTINCT merchant_state) >= 3
),
cards AS (
    SELECT client_id, day_key, card_id, COUNT(DISTINCT merchant_state) AS n
    FROM states JOIN alerts USING (client_id, day_key)
    GROUP BY client_id, day_key, card_id
),
days AS (
    SELECT client_id, day_key, MAX(n) AS most_states FROM cards
    GROUP BY client_id, day_key
)
SELECT most_states, COUNT(*) AS customer_days FROM days GROUP BY most_states ORDER BY most_states;

-- A07: Phân biệt lượt thử với lượt chi dương không ghi lỗi trong 24 tháng.
SELECT client_id, COUNT(*) AS attempts,
       COUNT(*) FILTER (WHERE NOT is_error AND amount > 0) AS spend_count,
       SUM(amount) FILTER (WHERE NOT is_error AND amount > 0) AS spending
FROM public.transactions_data
WHERE transaction_datetime >= DATE '2022-11-01' AND transaction_datetime < DATE '2024-11-01'
GROUP BY client_id ORDER BY spending DESC NULLS LAST;

-- A08: Đối chiếu khoảng đã kết thúc với khoảng còn mở ngay trước 01/11/2024.
WITH events AS (
    SELECT client_id, transaction_datetime AS dt,
           LAG(transaction_datetime) OVER (PARTITION BY client_id ORDER BY transaction_datetime, id) AS prev
    FROM public.transactions_data
    WHERE transaction_datetime < DATE '2024-11-01'
),
status AS (
    SELECT client_id, MAX(dt) AS last_seen,
           MAX(dt - prev) > INTERVAL '30 days' AS past_gap,
           MAX(dt) < DATE '2024-10-02' AS no_attempt_last_30d
    FROM events GROUP BY client_id
)
SELECT past_gap, no_attempt_last_30d, COUNT(*) AS customers
FROM status GROUP BY past_gap, no_attempt_last_30d;
