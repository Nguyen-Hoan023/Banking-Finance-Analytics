-- Chạy sau khi cả 4 lần Import đều thành công. Chỉ đọc, không thay đổi bảng.
-- Các mốc so sánh áp dụng cho bản CSV 01/2022–10/2024 trong dự án.
-- MDY chỉ có hiệu lực trong tab kết nối hiện tại. Đóng tab để trả về mặc định.
SET DateStyle = 'ISO, MDY';
WITH stats AS (
    SELECT count(*) AS attempts, count(DISTINCT client_id) AS n_users,
           count(DISTINCT card_id) AS n_cards, count(DISTINCT mcc) AS n_mcc,
           count(nullif(trim(errors), '')) AS n_errors,
           count(*) FILTER (WHERE errors LIKE '%,%') AS n_multi_errors,
           count(*) FILTER (WHERE pg_input_is_valid("date",'timestamp') IS NOT TRUE) AS n_bad_dates,
           min(CASE WHEN pg_input_is_valid("date",'timestamp') THEN "date"::timestamp::date END) AS d_min,
           max(CASE WHEN pg_input_is_valid("date",'timestamp') THEN "date"::timestamp::date END) AS d_max,
           sum(amount) AS sum_raw
    FROM public.transactions_data
)
SELECT v.test, v.expected, v.actual,
       CASE WHEN v.actual = v.expected THEN 'OK' ELSE 'CHECK' END AS status
FROM stats s
CROSS JOIN LATERAL (VALUES
    ('01 database', 'aurora_bank', current_database()::text),
    ('02 users_data', '2000', (SELECT count(*)::text FROM public.users_data)),
    ('03 mcc_codes', '109', (SELECT count(*)::text FROM public.mcc_codes)),
    ('04 cards_data', '6146', (SELECT count(*)::text FROM public.cards_data)),
    ('05 transactions_data', '157224', s.attempts::text),
    ('06 users with logs', '303', s.n_users::text),
    ('07 cards with logs', '896', s.n_cards::text),
    ('08 MCC with logs', '109', s.n_mcc::text),
    ('09 error attempts', '2738', s.n_errors::text),
    ('10 multiple errors', '18', s.n_multi_errors::text),
    ('11 invalid timestamps', '0', s.n_bad_dates::text),
    ('12 earliest day', '2022-01-01', s.d_min::text),
    ('13 latest day', '2024-10-31', s.d_max::text),
    ('14 signed amount incl. errors', '6874483.49', s.sum_raw::text),
    ('15 users with all location fields', '2000',
        (SELECT count(*)::text FROM public.users_data
         WHERE nullif(trim(address),'') IS NOT NULL AND nullif(trim(latitude),'') IS NOT NULL
           AND nullif(trim(longitude),'') IS NOT NULL)),
    ('16 cards with both source fields', '6146',
        (SELECT count(*)::text FROM public.cards_data
         WHERE nullif(trim(card_number),'') IS NOT NULL AND nullif(trim(cvv),'') IS NOT NULL)),
    ('17 non-numeric latitude in source', '45',
        (SELECT count(*)::text FROM public.users_data
         WHERE trim(latitude) !~ '^[+-]?[0-9]+([.][0-9]+)?$'))
) AS v(test, expected, actual)
ORDER BY v.test;
