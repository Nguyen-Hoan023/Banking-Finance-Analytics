-- A. Chạy trước khi sửa và sau COMMIT trong tab mới. Chỉ đọc metadata.
SELECT current_database() AS db, table_name, COUNT(*) AS so_cot,
       STRING_AGG(column_name || ' (' || data_type || ')', ', ' ORDER BY ordinal_position) AS cau_truc
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('users_data','cards_data','transactions_data','mcc_codes')
GROUP BY table_name ORDER BY table_name;

-- B. Số dòng và khóa. Đối chiếu 2.000 / 6.146 / 157.224 / 109.
SELECT 'users' AS bang, COUNT(*) AS dong, COUNT(DISTINCT id) AS ma FROM public.users_data
UNION ALL SELECT 'cards', COUNT(*), COUNT(DISTINCT id) FROM public.cards_data
UNION ALL SELECT 'transactions', COUNT(*), COUNT(DISTINCT id) FROM public.transactions_data
UNION ALL SELECT 'mcc', COUNT(*), COUNT(DISTINCT mcc_id) FROM public.mcc_codes;

-- C. Sau khi lưu cả hai bảng. Nếu đã đổi tên cột giao dịch, đối chiếu A rồi sửa tên trong SELECT.
-- Giả định còn giữ mọi lượt và amount có dấu. Không phụ thuộc cột ngày hay tên kênh.
SELECT COUNT(*) AS dong, COUNT(DISTINCT t.id) AS so_id,
       COUNT(*) - COUNT(u.id) AS thieu_khach,
       COUNT(*) - COUNT(c.id) AS thieu_the_dung_chu,
       COUNT(*) - COUNT(m.mcc_id) AS thieu_mcc,
       COUNT(*) FILTER (WHERE c.card_type = 'Credit' AND c.is_zero_credit_limit) AS luot_credit_0,
       COUNT(*) FILTER (WHERE t.mcc = '3722') AS ma_3722,
       COUNT(*) FILTER (WHERE t.mcc = '4112') AS ma_4112,
       SUM(t.amount) AS tong_goc
FROM public.transactions_data t
LEFT JOIN public.users_data u ON t.client_id = u.id
LEFT JOIN public.cards_data c ON t.card_id = c.id AND t.client_id = c.client_id
LEFT JOIN public.mcc_codes m ON t.mcc = m.mcc_id;

-- D. Chỉ chạy nếu còn errors gốc, NULL hoặc trống là không ghi lỗi.
-- Nếu đã tạo is_error kiểu boolean, thay điều kiện WHERE bằng WHERE t.is_error IS FALSE
-- sau khi xác nhận định nghĩa và không có NULL chưa phân loại.
WITH hop_le AS (
    SELECT t.amount, m.is_money_transfer
    FROM public.transactions_data t
    JOIN public.mcc_codes m ON t.mcc = m.mcc_id
    WHERE NULLIF(TRIM(t.errors),'') IS NULL
)
SELECT COUNT(*) AS khong_ghi_loi,
       SUM(amount) FILTER (WHERE amount > 0) AS chi,
       SUM(amount) FILTER (WHERE amount < 0) AS hoan_co_dau,
       SUM(amount) AS rong,
       SUM(amount) FILTER (WHERE amount > 0 AND is_money_transfer) AS chuyen_tien,
       SUM(amount) FILTER (WHERE amount > 0 AND NOT is_money_transfer) AS chi_tru_4829
FROM hop_le;

-- E. Nếu thời gian đã là timestamp và tên cột là transaction_datetime.
-- Nếu tên là "date" kiểu timestamp, đổi transaction_datetime thành "date".
-- Nếu "date" vẫn là TEXT gốc, dùng câu 8 trong 03_cards_in_place.sql thay câu này.
WITH ky AS (
    SELECT card_id, client_id, DATE_TRUNC('month',transaction_datetime)::date AS thang
    FROM public.transactions_data
)
SELECT COUNT(*) AS luot, COUNT(*) - COUNT(t.thang) AS thieu_ngay,
       COUNT(*) FILTER (WHERE t.thang < c.acct_open_date) AS truoc_mo,
       COUNT(*) FILTER (WHERE t.thang > c.expires) AS sau_han,
       COUNT(DISTINCT c.id) FILTER (WHERE t.thang > c.expires) AS the_sau_han
FROM ky t JOIN public.cards_data c ON t.card_id = c.id AND t.client_id = c.client_id;
