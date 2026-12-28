# 5.2A | Làm sạch trực tiếp public.users_data

Mở [02_users_in_place.sql](../SQL/03_data_cleaning/02_users_in_place.sql) trong tab Query Tool mới của aurora_bank, Auto commit bật. Lệnh BEGIN ở khối 2 mở giao dịch tường minh. Giữ cùng tab. Đây là phương án thay thế bản dùng view, không chạy nối tiếp hai bản.

**Đọc trước khi chạy.** Chạy cả file một lần để thử rồi tự hoàn tác. Sau đó nếu muốn lưu, chọn lần lượt các khối 1–8 bằng F5 và thực hiện mục 9. ALTER TABLE có thể chặn phiên khác đến khi kết thúc giao dịch. Nếu cần dừng, chạy ROLLBACK ngay. Nếu PostgreSQL báo có view phụ thuộc, hoàn tác và xem định nghĩa view, không tự xóa phụ thuộc.

## 1. Xác nhận đúng bảng trước khi sửa

Đọc kiểu dữ liệu hiện tại. Chỉ bắt đầu khi có đúng 5 dòng TEXT trong aurora_bank. Nếu có 7 dòng đã chuyển kiểu, chỉ chạy kiểm tra 6–8. Nếu trạng thái khác, dừng để đối chiếu.

```sql
SELECT current_database() AS db, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'users_data'
  AND column_name IN ('per_capita_income','yearly_income','total_debt',
                      'latitude','longitude','credit_score_bucket','debt_to_annual_income')
ORDER BY ordinal_position;
```

## 2. Mở giao dịch và kiểm tra điều kiện đầu vào

Chọn cả khối đến hết $check$;. BEGIN cho phép hoàn tác. SET LOCAL giới hạn thời gian đợi khóa. DO kiểm tra tự động, COALESCE coi NULL là chuỗi rỗng khi kiểm, !~ nghĩa là sai mẫu. Nếu sai nguồn, khác 2.000 dòng hoặc có tiền sai mẫu, PostgreSQL báo lỗi để tránh cắt nhầm chữ số. Thành công hiện DO.

```sql
BEGIN;
SET LOCAL lock_timeout = '5s';

DO $check$
BEGIN
    IF current_database() <> 'aurora_bank' THEN
        RAISE EXCEPTION 'Wrong database';
    END IF;
    IF (SELECT COUNT(*) FROM public.users_data) <> 2000
       OR EXISTS (
           SELECT 1 FROM public.users_data
           WHERE COALESCE(TRIM(per_capita_income),'') !~ '^[$][0-9]+$'
              OR COALESCE(TRIM(yearly_income),'') !~ '^[$][0-9]+$'
              OR COALESCE(TRIM(total_debt),'') !~ '^[$][0-9]+$'
       ) THEN
        RAISE EXCEPTION 'Check row count and money formats';
    END IF;
END
$check$;
```

## 3. Chuyển ba cột tiền

ALTER COLUMN đổi kiểu ngay trên bảng. USING quy định cách đọc giá trị cũ. TRIM bỏ khoảng trắng, SUBSTR từ vị trí 2 bỏ đúng ký hiệu $ đã kiểm ở câu 2. ::numeric tạo số chính xác. Ví dụ $1 thành 1. Không làm tròn, thay số 0 hay cắt ngoại lệ theo IQR. Kết quả ALTER TABLE.

```sql
ALTER TABLE public.users_data
    ALTER COLUMN per_capita_income TYPE numeric
        USING SUBSTR(TRIM(per_capita_income), 2)::numeric,
    ALTER COLUMN yearly_income TYPE numeric
        USING SUBSTR(TRIM(yearly_income), 2)::numeric,
    ALTER COLUMN total_debt TYPE numeric
        USING SUBSTR(TRIM(total_debt), 2)::numeric;
```

## 4. Chuyển riêng từng tọa độ

CASE ngoài kiểm tra chuỗi số trước khi ép kiểu, CASE trong kiểm giới hạn địa lý. Không có ELSE nên trường sai nhận NULL. Vẫn giữ kinh độ hợp lệ của 45 khách sai vĩ độ. COMMENT cập nhật ghi chú cũ. Sau COMMIT chỉ CSV còn chuỗi vĩ độ ban đầu.

```sql
ALTER TABLE public.users_data
    ALTER COLUMN latitude TYPE numeric USING (
        CASE WHEN TRIM(latitude) ~ '^[+-]?[0-9]+([.][0-9]+)?$' THEN
            CASE WHEN TRIM(latitude)::numeric BETWEEN -90 AND 90
                 THEN TRIM(latitude)::numeric END
        END
    ),
    ALTER COLUMN longitude TYPE numeric USING (
        CASE WHEN TRIM(longitude) ~ '^[+-]?[0-9]+([.][0-9]+)?$' THEN
            CASE WHEN TRIM(longitude)::numeric BETWEEN -180 AND 180
                 THEN TRIM(longitude)::numeric END
        END
    );
COMMENT ON COLUMN public.users_data.latitude IS 'Residential latitude. Invalid source values converted to NULL.';
```

## 5. Thêm hai cột tự tính

GENERATED ALWAYS AS ... STORED lưu giá trị tính tại bảng và tự tính lại khi dòng thay đổi. Không nhập trực tiếp hai cột này. Tỷ số 0,4 hiển thị 40% một lần trong Power BI. Thu nhập không dương hoặc điểm ngoài khoảng cho NULL. Không dùng ngưỡng DTI tháng 40%. Giữ tên num_credit_cards để các truy vấn cũ về số thẻ còn dùng được. COMMENT chỉ ghi nghĩa nghiệp vụ.

```sql
ALTER TABLE public.users_data
    ADD COLUMN debt_to_annual_income numeric
    GENERATED ALWAYS AS (
        CASE WHEN yearly_income > 0 THEN total_debt / yearly_income END
    ) STORED,
    ADD COLUMN credit_score_bucket text
    GENERATED ALWAYS AS (
        CASE
            WHEN credit_score BETWEEN 300 AND 579 THEN 'Poor'
            WHEN credit_score BETWEEN 580 AND 669 THEN 'Fair'
            WHEN credit_score BETWEEN 670 AND 739 THEN 'Good'
            WHEN credit_score BETWEEN 740 AND 799 THEN 'Very Good'
            WHEN credit_score BETWEEN 800 AND 850 THEN 'Excellent'
        END
    ) STORED;
COMMENT ON COLUMN public.users_data.num_credit_cards IS 'Total cards owned across all types in this dataset.';
```

## 6. Kiểm tra hồ sơ, tiền và tọa độ

COUNT(*) đếm hồ sơ, COUNT(cột) bỏ NULL. Mong đợi theo thứ tự 2.000 | 1.955 | 2.000 | 45 | 46.283.856 | 91.431.764 | 127.419.388 | 1 | 15 | 102 | 2.000 | 18 | 101. Ba tổng chỉ để kiểm tra chuyển đổi. Giữ nguyên current_age, không thêm tuổi quy đổi, giữ cả hai hồ sơ chung địa chỉ.

```sql
SELECT COUNT(*) AS ho_so,
       COUNT(latitude) AS vi_do, COUNT(longitude) AS kinh_do,
       COUNT(*) FILTER (WHERE latitude IS NULL) AS thieu_vi_do,
       SUM(per_capita_income) AS tong_dau_nguoi,
       SUM(yearly_income) AS tong_thu_nhap,
       SUM(total_debt) AS tong_no,
       MIN(yearly_income) AS thu_nhap_min,
       COUNT(*) FILTER (WHERE per_capita_income = 0) AS dau_nguoi_0,
       COUNT(*) FILTER (WHERE total_debt = 0) AS no_0,
       COUNT(debt_to_annual_income) AS so_ty_so,
       MIN(current_age) AS tuoi_min, MAX(current_age) AS tuoi_max
FROM public.users_data;
```

## 7. Đối soát nhóm điểm

Kiểm số người và điểm thực tế trong từng nhóm. Poor 81, Fair 348, Good 931, Very Good 474, Excellent 166. Đủ 2.000 người, không có nhóm NULL. Điểm thấp nhất quan sát là 480 dù quy tắc bắt đầu ở 300.

```sql
SELECT credit_score_bucket, COUNT(*) AS so_khach,
       MIN(credit_score) AS thap_nhat, MAX(credit_score) AS cao_nhat
FROM public.users_data
GROUP BY credit_score_bucket
ORDER BY MIN(credit_score);
```

## 8. Đối chiếu số thẻ theo từng chủ

Gộp thẻ theo chủ trước khi nối để mỗi khách chỉ có một dòng. IS DISTINCT FROM so sánh cả trường hợp NULL. Kết quả 2.000 | 6.146 | 0 | 0. Cột này tính cả Debit, Credit và Debit (Prepaid). Khi cần số thẻ Credit, lọc card_type trong cards_data.

```sql
WITH the AS (
    SELECT client_id, COUNT(*) AS so_the
    FROM public.cards_data
    GROUP BY client_id
)
SELECT COUNT(*) AS khach, SUM(u.num_credit_cards) AS tong_the,
       COUNT(*) FILTER (WHERE u.num_credit_cards IS DISTINCT FROM t.so_the) AS lech,
       COUNT(*) FILTER (WHERE t.client_id IS NULL) AS thieu_chu
FROM public.users_data u
LEFT JOIN the t ON t.client_id = u.id;
```

## 9. Chọn đúng một lệnh

- Đã khớp toàn bộ và muốn lưu, mở dòng mới trong cùng tab, gõ `COMMIT;` và chỉ chọn dòng đó để chạy.
- Có lỗi, số lệch hoặc mới tập thử, chạy `ROLLBACK;`. Nếu đã chạy cả file thành công, giao dịch đã hoàn tác, cần chạy lại 1–8 trước khi lưu.

Sau COMMIT chạy lại câu 1, 6–8. Câu 1 phải có 6 numeric và 1 text. Không chạy lại câu 2–5 trên bảng đã đổi kiểu. ROLLBACK không đảo ngược COMMIT.

**Thay đổi luồng xử lý.** CSV gốc là bản đối chiếu. Giữ riêng CSV, không import thẳng lại vào bảng đã đổi kiểu. Các kiểm tra cũ dùng TRIM trên tiền hoặc tọa độ chỉ phù hợp nguồn TEXT. Sau lưu dùng câu 6–8 để đối chiếu users_data. Các bảng còn lại chưa thay đổi. Không đưa địa chỉ và tọa độ nhà vào Power BI chia sẻ.
