-- 5.2C | Mở tab mới tại aurora_bank. Chạy lần lượt 1–5 cùng tab.
-- Nếu chạy cả file để thử sẽ hoàn tác. Chỉ lưu bằng COMMIT riêng sau khi kiểm.
-- 1. Mong đợi 109 | 109 | 108 | 0 | 0 | 0. Nếu đã có mcc_label và
-- is_money_transfer thì chỉ chạy 1, 4, 5. Không tự sửa mã đang được tham chiếu.
SELECT COUNT(*) AS dong, COUNT(DISTINCT mcc_id) AS ma,
       COUNT(DISTINCT TRIM(description)) AS mo_ta,
       COUNT(*) FILTER (WHERE mcc_id !~ '^[0-9]{4}$') AS sai_ma,
       COUNT(*) FILTER (WHERE NULLIF(TRIM(description),'') IS NULL) AS thieu_ten,
       COUNT(*) FILTER (WHERE description <> TRIM(description)) AS du_khoang_trang
FROM public.mcc_codes;

-- 2. Mở giao dịch. Dừng nếu nguồn chưa đạt yêu cầu.
BEGIN;
SET LOCAL lock_timeout = '5s';

DO $check$
BEGIN
    IF current_database() <> 'aurora_bank'
       OR (SELECT COUNT(*) FROM public.mcc_codes) <> 109
       OR EXISTS (SELECT 1 FROM public.mcc_codes
                  WHERE mcc_id !~ '^[0-9]{4}$' OR NULLIF(TRIM(description),'') IS NULL)
    THEN RAISE EXCEPTION 'Check database, MCC count, keys and descriptions';
    END IF;
END
$check$;

-- 3. Chỉ sửa mô tả dư khoảng trắng. UPDATE 0 là đúng trên bản hiện tại.
  UPDATE public.mcc_codes
  SET description = TRIM(description)
  WHERE description <> TRIM(description);

-- Giữ khóa và mô tả nguồn. Tạo nhãn riêng cho từng mã cùng cờ chuyển tiền.
ALTER TABLE public.mcc_codes
    ADD COLUMN mcc_label text GENERATED ALWAYS AS
        (mcc_id || ' - ' || description) STORED,
    ADD COLUMN is_money_transfer boolean GENERATED ALWAYS AS
        (mcc_id = '4829') STORED;

-- 4. Kỳ vọng 109 | 109 | 108 | 1.
SELECT COUNT(*) AS dong, COUNT(DISTINCT mcc_label) AS nhan,
       COUNT(DISTINCT description) AS mo_ta,
       COUNT(*) FILTER (WHERE is_money_transfer) AS chuyen_tien
FROM public.mcc_codes;

-- 5. Chỉ 4829 có cờ TRUE. Giữ Passenger Railways ở cả hai mã chờ xác minh.
SELECT mcc_id, mcc_label, is_money_transfer
FROM public.mcc_codes
WHERE mcc_id IN ('3722','4112','4829')
ORDER BY mcc_id;

-- 6. Nếu kết quả đúng và muốn lưu, bỏ qua ROLLBACK và chạy riêng COMMIT trong tab này.
ROLLBACK;
-- COMMIT;
