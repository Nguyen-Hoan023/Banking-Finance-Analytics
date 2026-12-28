# 5.2A | Làm sạch users_data trên PostgreSQL

Mở aurora_bank → Query Tool → Open File → [02_users_clean.sql](../SQL/03_data_cleaning/02_users_clean.sql). Chọn từng khối đánh số rồi nhấn F5. Chỉ câu 4 tạo đối tượng mới. Giữ nguyên bảng public.users_data. Không cần chạy lại bước 5.1 khi nguồn chưa đổi.

## 1. Kiểm tra tên view trước khi tạo

Kiểm tra đúng nơi làm việc. to_regclass tìm đối tượng theo tên mà không báo lỗi khi chưa có.

```sql
SELECT current_database() AS db,
       to_regclass('public.v_users_clean') AS view_da_co;
```

**Cách đọc** — Lần đầu mong đợi aurora_bank và NULL. Nếu khác database, mở lại Query Tool đúng nơi. Nếu đã có đối tượng, xem định nghĩa ở Views → Properties hoặc SQL trước khi dùng. Bỏ qua câu 4 nếu đã tạo đúng phiên bản. Không xóa hoặc ghi đè đối tượng khác.

## 2. Thử bỏ ký hiệu tiền và đổi kiểu

Sau khi 5.1 xác nhận định dạng, thử trên thu nhập năm. TRIM bỏ khoảng trắng hai đầu. SUBSTR bắt đầu từ ký tự 2 nên bỏ dấu $ đầu tiên. ::numeric đổi chuỗi thành số để cộng, chia và sắp theo giá trị. GROUP BY gom các giá trị giống nhau. LIMIT 5 hiển thị năm mức thấp nhất.

```sql
SELECT yearly_income AS chuoi_goc,
       SUBSTR(TRIM(yearly_income), 2)::numeric AS gia_tri_so,
       COUNT(*) AS so_khach
FROM public.users_data
GROUP BY yearly_income
ORDER BY gia_tri_so
LIMIT 5;
```

**Cách đọc** — Dòng đầu là $1 và 1. Giữ mức thấp này. Ở câu 4, cùng quy tắc được áp dụng cho cả ba trường tiền, có thêm kiểm tra mẫu để tránh cắt nhầm chữ số khi dữ liệu thay đổi.

## 3. Thử xử lý vĩ độ và kinh độ

WITH đặt tên cho kết quả trung gian chỉ trong câu này. ~ kiểm tra chuỗi có dạng số, cho phép dấu âm hoặc dương và phần thập phân. CASE chỉ ép kiểu khi đúng mẫu, thiếu ELSE thì trả NULL khi sai. BETWEEN kiểm cả hai đầu mút. FILTER chỉ giới hạn phép đếm.

```sql
WITH toa_do AS (
    SELECT CASE WHEN TRIM(latitude) ~ '^[+-]?[0-9]+([.][0-9]+)?$'
                THEN TRIM(latitude)::numeric END AS lat,
           CASE WHEN TRIM(longitude) ~ '^[+-]?[0-9]+([.][0-9]+)?$'
                THEN TRIM(longitude)::numeric END AS lon
    FROM public.users_data
)
SELECT COUNT(*) AS ho_so,
       COUNT(*) FILTER (WHERE lat BETWEEN -90 AND 90) AS vi_do_dat,
       COUNT(*) FILTER (WHERE lon BETWEEN -180 AND 180) AS kinh_do_dat
FROM toa_do;
```

**Cách đọc** — 2.000 hồ sơ, 1.955 vĩ độ và 2.000 kinh độ hợp lệ. Giữ 45 khách có vĩ độ giống ngày tháng. Đặt NULL riêng vĩ độ sai. Không suy đoán tọa độ, không điền 0.

## 4. Tạo view làm sạch nội bộ

Chọn trọn khối CREATE VIEW đến FROM parsed. Phần parsed chuyển kiểu. SELECT bên ngoài dùng lại các số đã chuyển để tính tỷ số, chia nhóm điểm, đổi tên và kiểm miền. Không có JOIN, DISTINCT hoặc WHERE loại khách.

```sql
CREATE VIEW public.v_users_clean AS
WITH parsed AS (
    SELECT id, current_age, retirement_age, birth_year, birth_month, gender,
           credit_score, num_credit_cards,
           CASE WHEN TRIM(per_capita_income) ~ '^[$][0-9]+$'
                THEN SUBSTR(TRIM(per_capita_income), 2)::numeric END AS per_capita_income,
           CASE WHEN TRIM(yearly_income) ~ '^[$][0-9]+$'
                THEN SUBSTR(TRIM(yearly_income), 2)::numeric END AS yearly_income,
           CASE WHEN TRIM(total_debt) ~ '^[$][0-9]+$'
                THEN SUBSTR(TRIM(total_debt), 2)::numeric END AS total_debt,
           CASE WHEN TRIM(latitude) ~ '^[+-]?[0-9]+([.][0-9]+)?$'
                THEN TRIM(latitude)::numeric END AS lat,
           CASE WHEN TRIM(longitude) ~ '^[+-]?[0-9]+([.][0-9]+)?$'
                THEN TRIM(longitude)::numeric END AS lon
    FROM public.users_data
)
SELECT id, current_age, retirement_age, birth_year, birth_month, gender,
       per_capita_income, yearly_income, total_debt,
       CASE WHEN yearly_income > 0
            THEN total_debt / yearly_income END AS debt_to_annual_income,
       credit_score,
       CASE
           WHEN credit_score BETWEEN 300 AND 579 THEN 'Poor'
           WHEN credit_score BETWEEN 580 AND 669 THEN 'Fair'
           WHEN credit_score BETWEEN 670 AND 739 THEN 'Good'
           WHEN credit_score BETWEEN 740 AND 799 THEN 'Very Good'
           WHEN credit_score BETWEEN 800 AND 850 THEN 'Excellent'
       END AS credit_score_bucket,
       num_credit_cards AS total_cards,
       CASE WHEN lat BETWEEN -90 AND 90 THEN lat END AS latitude,
       CASE WHEN lon BETWEEN -180 AND 180 THEN lon END AS longitude
FROM parsed;
```

**Cách đọc** — Thông báo CREATE VIEW là kết quả bình thường. Nếu đang tắt Auto-commit, lưu giao dịch bằng Commit khi đã kiểm tra. Refresh mục Schemas → public → Views. View lưu truy vấn và phản ánh thay đổi của bảng nguồn khi đọc.

### Những quyết định khi tạo view

- U01–U02. Giữ nguyên ID, tuổi và đặc điểm hồ sơ. Bỏ address khỏi view, vẫn giữ tại nguồn. Tọa độ nơi ở chỉ phục vụ kiểm tra nội bộ. Khi tạo mô hình Power BI, chọn riêng các trường cần thiết, loại tọa độ và không công bố mã khách.
- U03. Mẫu tiền yêu cầu dấu $ và ít nhất một chữ số theo bản đã kiểm tra ở 5.1. Nếu tệp mới có phần thập phân, số âm hoặc dấu phân cách, cần kiểm tra lại trước khi dùng. Giá trị sai mẫu trả NULL. Giữ cả số 0 và ngoại lệ hợp lệ.
- U04. Chia tổng dư nợ cho thu nhập năm khi mẫu dương. Nếu thu nhập thiếu hoặc không dương, trả NULL. Ví dụ minh họa, nợ 15.000 và thu nhập 50.000 cho 0,30. Định dạng Percentage một lần trong Power BI thành 30%. Thiếu nghĩa vụ trả nợ tháng nên không dùng ngưỡng DTI 40%.
- U05–U07. Hai trục tọa độ được xử lý độc lập. AS total_cards chỉ đổi tên trong view. Điểm giữ nguyên bên cạnh nhóm điểm để còn khả năng kiểm tra biên.

## 5. Kiểm tra hồ sơ và tuổi so với nguồn

FULL JOIN giữ cả hai phía để phát hiện hồ sơ biến mất hoặc phát sinh. IS DISTINCT FROM so sánh được cả trường hợp một bên là NULL.

```sql
SELECT COUNT(*) AS so_dong,
       COUNT(DISTINCT v.id) AS so_id,
       MIN(v.id) AS id_min,
       MAX(v.id) AS id_max,
       COUNT(*) FILTER (WHERE v.current_age IS DISTINCT FROM u.current_age) AS lech_tuoi
FROM public.users_data u
FULL JOIN public.v_users_clean v ON v.id = u.id;
```

**Cách đọc** — 2.000 | 2.000 | 0 | 1.999 | 0. Không tính lại tuổi từ năm sinh vì chưa có ngày chốt tuổi. Giữ cả khách 101 tuổi và các hồ sơ chung địa chỉ.

## 6. Kiểm tra tiền, tỷ số và tọa độ sau xử lý

COUNT(cột) bỏ NULL nhưng vẫn đếm số 0. Câu này phát hiện trường hợp chuyển kiểu làm mất giá trị.

```sql
SELECT COUNT(per_capita_income) AS so_thu_nhap_dau_nguoi,
       COUNT(yearly_income) AS so_thu_nhap_nam,
       COUNT(total_debt) AS so_no,
       MIN(yearly_income) AS thu_nhap_thap_nhat,
       COUNT(*) FILTER (WHERE per_capita_income = 0) AS thu_nhap_dau_nguoi_0,
       COUNT(*) FILTER (WHERE total_debt = 0) AS no_0,
       COUNT(debt_to_annual_income) AS so_ty_so,
       COUNT(latitude) AS so_vi_do,
       COUNT(longitude) AS so_kinh_do
FROM public.v_users_clean;
```

**Cách đọc** — 2.000 | 2.000 | 2.000 | 1 | 15 | 102 | 2.000 | 1.955 | 2.000. Mọi người có thu nhập năm dương trong bản này. Nếu số trường tiền giảm, xem lại chuỗi gốc và quy tắc định dạng.

## 7. Đối chiếu nhóm điểm tín dụng

GROUP BY đếm khách từng nhóm. MIN và MAX cho biết điểm quan sát thực tế, có thể nằm sâu hơn biên quy định.

```sql
SELECT credit_score_bucket AS nhom,
       COUNT(*) AS so_khach,
       MIN(credit_score) AS diem_thap_nhat,
       MAX(credit_score) AS diem_cao_nhat
FROM public.v_users_clean
GROUP BY credit_score_bucket
ORDER BY MIN(credit_score);
```

**Cách đọc** — Poor 81, Fair 348, Good 931, Very Good 474, Excellent 166. Tổng 2.000. Không có nhóm NULL. Nếu có điểm ngoài 300–850, giữ điểm gốc và kiểm tra riêng.

## 8. Đối chiếu số thẻ theo từng chủ

Gộp bảng thẻ thành một dòng mỗi chủ rồi mới ghép. Nếu nối trực tiếp, mỗi thẻ sẽ lặp lại tổng số thẻ của chủ. LEFT JOIN giữ cả hồ sơ không tìm thấy thẻ.

```sql
WITH the AS (
    SELECT client_id, COUNT(*) AS so_the
    FROM public.cards_data
    GROUP BY client_id
)
SELECT SUM(v.total_cards) AS tong_the,
       COUNT(*) FILTER (WHERE v.total_cards IS DISTINCT FROM t.so_the) AS khach_lech
FROM public.v_users_clean v
LEFT JOIN the t ON t.client_id = v.id;
```

**Cách đọc** — 6.146 thẻ, 0 khách lệch. total_cards gồm Credit, Debit và Debit (Prepaid). Muốn đếm riêng Credit, lọc card_type trong bảng thẻ.

**Hoàn tất** khi câu 5–8 đều khớp [Data Quality Report](04_7_data_quality_report.md). Nếu lệch, kiểm tra phần tương ứng trong view và dữ liệu đầu vào trước khi làm sạch cards_data.
