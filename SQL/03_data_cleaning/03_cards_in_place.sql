-- Mở tab Query Tool mới của aurora_bank, giữ nguyên tab. Chạy cả file để thử với ROLLBACK cuối file. Khi muốn lưu, chọn lần lượt khối 1–8 rồi chạy riêng COMMIT ở cùng tab. Nếu lỗi hoặc chưa chắc, chạy ROLLBACK ngay. ALTER TABLE có thể khóa bảng, không để giao dịch mở khi nghỉ.
-- 1. Kiểm tra đúng bảng
-- Phải thấy aurora_bank và 3 cột text. Nếu đã là numeric và date, chỉ chạy kiểm tra 5–8.
SELECT current_database() AS db, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'cards_data'
  AND column_name IN ('credit_limit','acct_open_date','expires');

-- 2. Mở giao dịch và kiểm tra định dạng
-- Chọn toàn bộ khối. BEGIN mở giao dịch. SET LOCAL giới hạn chờ khóa. DO dừng nếu sai database, số dòng hoặc có trường thiếu hay sai mẫu. COALESCE thay NULL bằng chuỗi rỗng khi kiểm. !~ nghĩa là không khớp. Thành công hiện DO.
BEGIN;
SET LOCAL lock_timeout = '15s';

DO $check$
DECLARE
    mau text := '^(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)-[0-9]{2}$';
BEGIN
    IF current_database() <> 'aurora_bank'
       OR (SELECT COUNT(*) FROM public.cards_data) <> 6146
       OR EXISTS (
           SELECT 1 FROM public.cards_data
           WHERE COALESCE(TRIM(credit_limit),'') !~ '^[$][0-9]+$'
              OR COALESCE(acct_open_date,'') !~ mau
              OR COALESCE(expires,'') !~ mau
       ) THEN
        RAISE EXCEPTION 'Check database, row count or source formats';
    END IF;
END
$check$;

-- 3. Đổi kiểu trực tiếp một lần cho ba cột
-- USING chỉ cách chuyển từng giá trị. Sau kiểm tra, SUBSTR từ ký tự 2 bỏ $. Giữ mọi giá trị kể cả 0 và mức cao. TO_DATE đọc tên tháng tiếng Anh và năm hai chữ số. Jan-20 thành 2020-01-01, Dec-99 thành 1999-12-01. Ngày 01 chỉ là quy ước. COMMENT cập nhật mô tả cột.
ALTER TABLE public.cards_data
    ALTER COLUMN credit_limit TYPE numeric
        USING SUBSTR(TRIM(credit_limit), 2)::numeric,
    ALTER COLUMN acct_open_date TYPE date
        USING TO_DATE(acct_open_date, 'Mon-YY'),
    ALTER COLUMN expires TYPE date
        USING TO_DATE(expires, 'Mon-YY');

COMMENT ON COLUMN public.cards_data.credit_limit IS 'Recorded limit, including zero. Check card type before aggregation.';
COMMENT ON COLUMN public.cards_data.acct_open_date IS 'Account opening month. Day 01 is a placeholder.';
COMMENT ON COLUMN public.cards_data.expires IS 'Expiry month. Day 01 is a placeholder.';

-- 4. Thêm ba cờ tự tính
-- STORED lưu kết quả và tự cập nhật khi dữ liệu đầu vào đổi. TRUE chỉ đánh dấu trường hợp cần xem. Cờ số 0 áp dụng cho mọi loại thẻ. PIN chỉ có năm nên không so ngày, không suy ra nguyên nhân Bad PIN. Không thêm trạng thái hết hạn theo ngày hiện tại.
ALTER TABLE public.cards_data
    ADD COLUMN is_zero_credit_limit boolean
        GENERATED ALWAYS AS (credit_limit = 0) STORED,
    ADD COLUMN same_open_expiry_month boolean
        GENERATED ALWAYS AS (acct_open_date = expires) STORED,
    ADD COLUMN pin_year_after_expiry boolean
        GENERATED ALWAYS AS (
            year_pin_last_changed > EXTRACT(YEAR FROM expires)
        ) STORED;

-- 5. Kiểm tra tổng và ngoại lệ
-- Theo thứ tự 6.146 | 2.000 | 9.238 | 88.179.698 | 31 | 248 | 268 | 5.902 | 5.500. Năm mở 1991–2020, năm hết hạn 1997–2024. Tổng hạn mức mọi loại chỉ dùng đối soát, không dùng làm mẫu số Q8.
SELECT COUNT(*) AS so_the, COUNT(DISTINCT client_id) AS so_chu,
       SUM(num_cards_issued) AS so_phat_hanh,
       SUM(credit_limit) AS tong_kiem_tra,
       COUNT(*) FILTER (WHERE is_zero_credit_limit) AS han_muc_0,
       COUNT(*) FILTER (WHERE same_open_expiry_month) AS cung_thang,
       COUNT(*) FILTER (WHERE pin_year_after_expiry) AS pin_sau_han,
       COUNT(*) FILTER (WHERE expires < DATE '2024-10-01') AS han_truoc_thang_10,
       COUNT(*) FILTER (WHERE has_chip) AS co_chip,
       MIN(acct_open_date) AS mo_dau, MAX(acct_open_date) AS mo_cuoi,
       MIN(expires) AS han_dau, MAX(expires) AS han_cuoi,
       COUNT(*) FILTER (WHERE expires < acct_open_date) AS han_truoc_mo
FROM public.cards_data;

-- 6. Kiểm tra cơ cấu thẻ
-- Chạy từng SELECT. Debit 3.511, Credit 2.057, Debit (Prepaid) 578. Trong Credit có 26 thẻ hạn mức 0 thuộc 25 chủ. Mastercard 3.209, Visa 2.326, Amex 402, Discover 209. Giữ các nhãn nguồn.
SELECT card_type, COUNT(*) AS so_the,
       COUNT(*) FILTER (WHERE is_zero_credit_limit) AS the_0,
       COUNT(DISTINCT client_id) FILTER (WHERE is_zero_credit_limit) AS chu_the_0
FROM public.cards_data
GROUP BY card_type;

SELECT card_brand, COUNT(*) AS so_the
FROM public.cards_data
GROUP BY card_brand;

-- 7. Kiểm tra mẫu số Q8 theo khách
-- Kết quả 1.313 và 12. Cộng mỗi thẻ Credit một lần trước khi nối giao dịch. Khi tính Q8 sau này, chia chi Credit cho NULLIF(tong, 0) để mẫu bằng 0 trả NULL. Không loại khoản chi trên thẻ có hạn mức 0.
WITH han_muc AS (
    SELECT client_id, SUM(credit_limit) AS tong, MIN(credit_limit) AS nho_nhat
    FROM public.cards_data
    WHERE card_type = 'Credit'
    GROUP BY client_id
)
SELECT COUNT(*) AS chu_credit,
       COUNT(*) FILTER (WHERE tong = 0) AS tong_bang_0,
       COUNT(*) FILTER (WHERE nho_nhat = 0 AND tong > 0) AS co_ca_hai
FROM han_muc;

-- 8. Kiểm tra tháng giao dịch và chủ thẻ
-- Kết quả 157.224 | 0 | 0 | 106.870 | 854. Dành cho lúc transactions_data.date còn là TEXT. So cùng cấp tháng, không loại lượt sau hạn. Cờ sau hạn thuộc từng giao dịch, sẽ xử lý ở 5.3.
WITH luot AS (
    SELECT card_id, client_id, use_chip, amount,
           DATE_TRUNC('month', TO_DATE(SPLIT_PART("date",' ',1),'MM/DD/YY')::timestamp)::date AS thang
    FROM public.transactions_data
)
SELECT COUNT(*) AS so_luot,
       COUNT(*) - COUNT(c.id) AS thieu_the_dung_chu,
       COUNT(*) FILTER (WHERE t.thang < c.acct_open_date) AS truoc_mo,
       COUNT(*) FILTER (WHERE t.thang > c.expires) AS sau_han,
       COUNT(DISTINCT c.id) FILTER (WHERE t.thang > c.expires) AS the_sau_han,
       COUNT(*) FILTER (WHERE t.use_chip = 'Chip Transaction' AND NOT c.has_chip) AS sai_chip,
       COUNT(*) FILTER (WHERE c.card_type = 'Credit' AND c.is_zero_credit_limit) AS luot_credit_0,
       SUM(t.amount) AS tong_goc
FROM luot t LEFT JOIN public.cards_data c
    ON c.id = t.card_id AND c.client_id = t.client_id;

-- 8b. Đối chiếu với users_data sau 5.2A. Mong đợi 2.000 và 0.
WITH so_the AS (
    SELECT client_id, COUNT(*) AS tong
    FROM public.cards_data
    GROUP BY client_id
)
SELECT COUNT(*) AS so_khach,
       COUNT(*) FILTER (WHERE u.num_credit_cards IS DISTINCT FROM s.tong) AS lech
FROM public.users_data u
LEFT JOIN so_the s ON s.client_id = u.id;

-- 9. Mặc định hoàn tác. Để lưu thay vì hoàn tác, bỏ qua dòng dưới và chạy riêng COMMIT.
ROLLBACK;
-- COMMIT;
