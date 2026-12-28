-- 08.2 | Chỉ đọc. Mở Query Tool mới trên aurora_bank và chạy cả file.
-- Năm dòng READY cho lần cài đầu. Dòng calendar là số ngày dự kiến của lịch đủ năm.
WITH sources AS (
    SELECT 'users_data' AS source_name, 'dim_customer' AS target_name,
           COUNT(*) AS actual_rows, 2000 AS expected_rows
    FROM public.users_data
    UNION ALL
    SELECT 'cards_data', 'dim_card', COUNT(*), 6146 FROM public.cards_data
    UNION ALL
    SELECT 'mcc_codes', 'dim_mcc', COUNT(*), 109 FROM public.mcc_codes
    UNION ALL
    SELECT 'transactions_data', 'fact_transaction', COUNT(*), 157224
    FROM public.transactions_data
    UNION ALL
    SELECT 'calendar (derived)', 'dim_date',
           (DATE_TRUNC('year', MAX(transaction_datetime)) + INTERVAL '1 year')::date
             - DATE_TRUNC('year', MIN(transaction_datetime))::date, 1096
    FROM public.transactions_data
)
SELECT current_database() AS db, s.source_name, s.actual_rows, s.expected_rows,
       s.target_name,
       CASE
           WHEN current_database() <> 'aurora_bank' THEN 'CHECK DATABASE'
           WHEN s.actual_rows IS DISTINCT FROM s.expected_rows THEN 'CHECK SOURCE'
           WHEN t.relkind = 'v' THEN 'VIEW EXISTS'
           WHEN t.oid IS NOT NULL THEN 'NAME IN USE'
           WHEN NOT has_schema_privilege('public', 'CREATE') THEN 'CHECK CREATE PRIVILEGE'
           ELSE 'READY'
       END AS status
FROM sources s
LEFT JOIN pg_catalog.pg_class t
    ON t.relnamespace = 'public'::regnamespace AND t.relname = s.target_name
ORDER BY s.source_name;
