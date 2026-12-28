-- 08.7 | Đối chiếu Matrix Power BI theo credit_score_bucket.
-- Gom danh mục thẻ và hoạt động RIÊNG theo khách trước khi ghép với hồ sơ.
WITH portfolio AS (
    SELECT client_id, COUNT(*) AS card_count,
           SUM(credit_limit) FILTER (WHERE card_type = 'Credit') AS credit_limit
    FROM public.dim_card
    GROUP BY client_id
),
activity AS (
    SELECT client_id, COUNT(*) AS attempts,
           SUM(amount) FILTER (WHERE NOT is_error AND amount > 0) AS spending
    FROM public.fact_transaction
    GROUP BY client_id
)
SELECT u.credit_score_bucket,
       COUNT(*) AS customers,
       SUM(p.card_count) AS cards,
       SUM(p.credit_limit) AS credit_limit,
       COUNT(a.client_id) AS customers_with_logs,
       SUM(a.attempts) AS attempts,
       SUM(a.spending) AS gross_spending
FROM public.dim_customer u
LEFT JOIN portfolio p ON p.client_id = u.client_id
LEFT JOIN activity a ON a.client_id = u.client_id
GROUP BY u.credit_score_bucket
ORDER BY MIN(u.credit_score);
