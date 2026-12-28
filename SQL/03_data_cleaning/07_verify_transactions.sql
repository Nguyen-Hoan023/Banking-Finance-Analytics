-- Chạy trong tab mới sau khi chạy file 06. Chỉ đọc.
SELECT current_database() AS db, count(*) AS so_cot,
       count(*) FILTER (WHERE column_name='transaction_datetime'
                       AND data_type='timestamp without time zone') AS ngay_dung_kieu
FROM information_schema.columns
WHERE table_schema='public' AND table_name='transactions_data';

-- Mong đợi aurora_bank | 18 | 1 ở trên. Chỉ khi đúng mới chạy phần sau.
SELECT count(*) AS luot, count(DISTINCT id) AS so_id,
       count(*) FILTER (WHERE is_error) AS loi,
       count(*) FILTER (WHERE is_bad_pin) AS pin,
       count(*) FILTER (WHERE is_multiple_errors) AS da_loi,
       count(*) FILTER (WHERE is_location_inconsistent) AS dia_diem,
       count(*) FILTER (WHERE is_after_expiry) AS sau_han,
       sum(amount) AS tong_goc,
       sum(amount) FILTER (WHERE NOT is_error AND amount>0) AS chi,
       sum(amount) FILTER (WHERE NOT is_error AND amount<0) AS hoan,
       sum(amount) FILTER (WHERE NOT is_error) AS rong
FROM public.transactions_data;

-- 3. Sáu nhóm theo dấu tiền và trạng thái lỗi.
SELECT is_error, transaction_type, count(*) AS luot, sum(amount) AS so_tien
FROM public.transactions_data
GROUP BY is_error, transaction_type
ORDER BY is_error, transaction_type;

-- 4. Tách mã khi cần. Không SUM(amount) ở cấp mã lỗi.
SELECT trim(e.code) AS ma_loi, count(DISTINCT t.id) AS luot
FROM public.transactions_data t
CROSS JOIN LATERAL unnest(string_to_array(t.errors, ',')) AS e(code)
WHERE t.is_error
GROUP BY trim(e.code)
ORDER BY luot DESC;

-- 5. Kiểm tra cờ sau hạn còn khớp sau khi thay đổi danh mục thẻ.
SELECT count(*) - count(c.id) AS thieu_the_dung_chu,
       count(*) FILTER (WHERE t.is_after_expiry IS DISTINCT FROM
           (date_trunc('month', t.transaction_datetime)::date > c.expires)) AS lech_co
FROM public.transactions_data t
LEFT JOIN public.cards_data c ON c.id=t.card_id AND c.client_id=t.client_id;
