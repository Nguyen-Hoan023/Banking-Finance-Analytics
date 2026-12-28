# 5.3 | Làm sạch trực tiếp public.transactions_data

Dùng [06_transactions_in_place.sql](../SQL/03_data_cleaning/06_transactions_in_place.sql) trên aurora_bank. File 06 tự COMMIT khi chạy toàn bộ và vượt kiểm tra. Mở tab mới với Auto commit bật. Chạy một lần khi còn 12 cột nguồn và cards_data.expires đã là DATE. Đọc hướng dẫn trước khi chạy. Nếu muốn tập, thay COMMIT bằng ROLLBACK trong tab và chỉ chọn đến dòng ROLLBACK. Sau khi lưu không chạy lại file 06 và không nhập thẳng CSV cũ vào cấu trúc mới.

## 1. Kiểm tra trước khi thay đổi. Nếu có ERROR, chạy ROLLBACK trong cùng tab.

Mở giao dịch tường minh. SET LOCAL giới hạn thời gian chờ khóa và đặt tháng trước ngày trong phiên này. DO kiểm đúng database, 12 cột, số dòng, định dạng, số tiền và kênh. LOCK ngăn thay đổi đồng thời. Nếu lỗi hãy ROLLBACK ngay trong cùng tab. Không giữ khóa khi nghỉ.

```sql
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL DateStyle = 'ISO, MDY';

DO $check$
BEGIN
    IF current_database() <> 'aurora_bank' THEN RAISE EXCEPTION 'Wrong database'; END IF;
    LOCK TABLE public.cards_data IN SHARE MODE;
    LOCK TABLE public.transactions_data IN ACCESS EXCLUSIVE MODE;
    IF (SELECT count(*) FROM information_schema.columns
        WHERE table_schema='public' AND table_name='transactions_data') <> 12
       OR (SELECT count(*) FROM information_schema.columns
           WHERE table_schema='public' AND table_name='transactions_data'
             AND column_name IN ('date','use_chip') AND data_type='text') <> 2
       OR (SELECT count(*) FROM public.transactions_data) <> 157224
       OR EXISTS (SELECT FROM public.transactions_data
                  WHERE pg_input_is_valid("date",'timestamp') IS NOT TRUE
                     OR "date" !~ '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{2} [0-9]{1,2}:[0-9]{2}$'
                     OR amount IS NULL OR use_chip IS NULL
                     OR trim(use_chip) NOT IN ('Chip Transaction','Online Transaction','Swipe Transaction'))
    THEN RAISE EXCEPTION 'Check source or previous migration'; END IF;
END
$check$;
```

## 2. Đổi tên và chuyển thời gian một lần, giữ nguyên giờ và phút gốc.

RENAME giữ dữ liệu. USING chỉ cách chuyển TEXT sang timestamp, giữ cả giờ phút. Nguồn chưa cho biết múi giờ nên không tự chuyển sang UTC. Cột is_after_expiry cần tra bảng khác nên tạo cột thường.

```sql
ALTER TABLE public.transactions_data RENAME COLUMN "date" TO transaction_datetime;
ALTER TABLE public.transactions_data RENAME COLUMN use_chip TO transaction_method;
ALTER TABLE public.transactions_data
    ALTER COLUMN transaction_datetime TYPE timestamp without time zone USING transaction_datetime::timestamp,
    ADD COLUMN is_after_expiry boolean;
```

## 3. Chỉ so tháng với tháng. Giữ nguyên số tiền và mọi lượt có lỗi.

UPDATE ... FROM ghép cả thẻ và chủ. DATE_TRUNC đưa về đầu tháng. Nếu thẻ hết hạn Oct-24 thì mọi lượt trong tháng 10 vẫn có cờ false. NULLIF kết hợp TRIM đổi ô trống thành NULL. Giữ ZIP là chữ và không lấy địa chỉ nhà điền cho merchant.

```sql
UPDATE public.transactions_data t
SET is_after_expiry = date_trunc('month',t.transaction_datetime)::date > c.expires,
    errors = nullif(trim(t.errors),''),
    transaction_method = trim(t.transaction_method),
    merchant_city = nullif(trim(t.merchant_city),''),
    merchant_state = nullif(trim(t.merchant_state),''),
    zip = nullif(trim(t.zip),'')
FROM public.cards_data c
WHERE c.id=t.card_id AND c.client_id=t.client_id;
```

## 4. Năm cột tự tính. Tách trạng thái lỗi khỏi dấu tiền.

Các cột STORED tự tính lại khi giá trị cùng dòng thay đổi. is_bad_pin tìm đúng mã kể cả khi có nhiều lỗi. is_location_inconsistent chỉ đánh dấu ONLINE trên kênh khác Online. Không tự điền bang hoặc kết luận gian lận. Với Q10 cần lọc danh sách bang Mỹ và tách DC, quốc gia, trường hợp chưa biết.

```sql
ALTER TABLE public.transactions_data
    ADD COLUMN is_error boolean GENERATED ALWAYS AS (nullif(trim(errors),'') IS NOT NULL) STORED,
    ADD COLUMN is_bad_pin boolean GENERATED ALWAYS AS
        (coalesce(errors ~ '(^|,)[ ]*Bad PIN[ ]*(,|$)',false)) STORED,
    ADD COLUMN is_multiple_errors boolean GENERATED ALWAYS AS
        (coalesce(errors LIKE '%,%', false)) STORED,
    ADD COLUMN transaction_type text GENERATED ALWAYS AS
        (CASE WHEN amount>0 THEN 'Spend' WHEN amount<0 THEN 'Refund' WHEN amount=0 THEN 'Zero' END) STORED,
    ADD COLUMN is_location_inconsistent boolean GENERATED ALWAYS AS
        (coalesce(merchant_city='ONLINE' AND transaction_method <> 'Online Transaction',false)) STORED;

COMMENT ON COLUMN public.transactions_data.transaction_datetime IS 'Source local time, MDY. Time zone unknown.';
COMMENT ON COLUMN public.transactions_data.is_after_expiry IS 'Snapshot by expiry month. Recompute on card or transaction updates.';
COMMENT ON COLUMN public.transactions_data.transaction_type IS 'Amount sign only. Filter is_error=false separately.';
```

## 5. Kiểm tra trước COMMIT. Sai mốc sẽ hủy giao dịch.

DO không trả bảng. Nếu một mốc không khớp, RAISE EXCEPTION làm giao dịch thất bại. Kiểm cả số ID, tháng, giá trị tiền, chủ thẻ, MCC chuyển tiền và các ngoại lệ. Chỉ dùng các mốc này cho bộ nguồn hiện tại.

```sql
DO $verify$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM public.transactions_data
        HAVING count(*)=157224 AND count(DISTINCT id)=157224
           AND count(DISTINCT client_id)=303 AND count(DISTINCT card_id)=896 AND count(DISTINCT mcc)=109
           AND min(transaction_datetime)::date=DATE '2022-01-01' AND max(transaction_datetime)::date=DATE '2024-10-31'
           AND count(DISTINCT date_trunc('month',transaction_datetime))=34
           AND count(*) FILTER (WHERE is_error)=2738
           AND count(*) FILTER (WHERE is_bad_pin)=395
           AND count(*) FILTER (WHERE is_multiple_errors)=18
           AND count(*) FILTER (WHERE transaction_method='Chip Transaction')=112114
           AND count(*) FILTER (WHERE transaction_method='Swipe Transaction')=27327
           AND count(*) FILTER (WHERE transaction_method='Online Transaction')=17783
           AND count(*) FILTER (WHERE NOT is_error AND amount>0)=146292
           AND count(*) FILTER (WHERE NOT is_error AND amount<0)=8075
           AND count(*) FILTER (WHERE is_location_inconsistent)=138
           AND count(*) FILTER (WHERE merchant_state IS NULL)=17921
           AND count(*) FILTER (WHERE zip IS NULL)=19106
           AND count(is_after_expiry)=157224
           AND count(*) FILTER (WHERE is_after_expiry)=106870
           AND count(DISTINCT card_id) FILTER (WHERE is_after_expiry)=854
           AND count(*) FILTER (WHERE transaction_type='Refund')=8184
           AND count(*) FILTER (WHERE transaction_type='Zero')=121
           AND sum(amount)=6874483.49
           AND sum(amount) FILTER (WHERE NOT is_error AND transaction_type='Spend')=7533887.55
           AND sum(amount) FILTER (WHERE NOT is_error)=6706704.55
    ) THEN RAISE EXCEPTION 'Transaction baseline mismatch'; END IF;
    IF NOT EXISTS (
        SELECT 1 FROM public.transactions_data t
        JOIN public.cards_data c ON c.id=t.card_id AND c.client_id=t.client_id
        JOIN public.users_data u ON u.id=t.client_id
        JOIN public.mcc_codes m ON m.mcc_id=t.mcc
        HAVING count(*)=157224 AND count(*) FILTER (WHERE t.transaction_datetime<c.acct_open_date)=0
           AND count(*) FILTER (WHERE c.card_type='Credit' AND c.credit_limit=0)=432
           AND count(*) FILTER (WHERE NOT c.has_chip AND t.transaction_method='Chip Transaction')=0
           AND sum(t.amount) FILTER (WHERE NOT t.is_error AND t.amount>0 AND m.mcc_id='4829')=575740
    ) THEN RAISE EXCEPTION 'Join baseline mismatch'; END IF;
END
$verify$;
```

## 6. Lưu thay đổi nếu các mốc khớp.

Chỉ chạy COMMIT sau khi khối 5 đã thành công. SELECT cuối là kiểm tra nhanh, không cần COMMIT thêm. Sau đó mở kết nối khác.

```sql
COMMIT;

SELECT count(*) AS rows_ok, count(*) FILTER (WHERE is_error) AS errors,
       count(*) FILTER (WHERE is_bad_pin) AS pin, count(*) FILTER (WHERE is_after_expiry) AS after_expiry,
       sum(amount) FILTER (WHERE NOT is_error) AS net
FROM public.transactions_data;
```

## Xác nhận sau lưu

Mở [07_verify_transactions.sql](../SQL/03_data_cleaning/07_verify_transactions.sql) trong tab mới. Chạy riêng từng SELECT.

1. aurora_bank, 18 cột và 1 cột thời gian đúng kiểu. Nếu vẫn 12 cột, xem lỗi đầu tiên trong Messages của tab 06.
2. 157.224 dòng và ID. Lỗi 2.738, PIN 395, đa lỗi 18, địa điểm bất nhất 138, sau hạn 106.870. Tổng 6.874.483,49. Chi 7.533.887,55, hoàn −827.183,00, ròng 6.706.704,55.
3. Spend / Refund / Zero không ghi lỗi có 146.292 / 8.075 / 119 lượt. Có lỗi có 2.627 / 109 / 2. Khi tính chi phải lọc is_error = false và transaction_type = 'Spend'.
4. Tách theo dấu phẩy có 2.756 cặp mã trên 2.738 lượt. Không cộng tiền sau tách. Không ghi lỗi chưa xác nhận quyết toán.
5. Hai cột đều 0. is_after_expiry phản ánh thời điểm chạy. Nếu cập nhật ngày giao dịch, thẻ hoặc hạn thẻ, tính lại cờ cho dòng liên quan và kiểm lại.

Sau khi đổi tên, dùng transaction_datetime và transaction_method thay tên cũ trong SQL phân tích. Nếu thời gian chờ khóa vượt 5 giây, kiểm tra các tab đang có giao dịch mở trước khi chạy lại.
