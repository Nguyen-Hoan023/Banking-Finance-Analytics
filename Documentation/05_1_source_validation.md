# 5.1 | Source Validation – Kiểm tra nguồn trước làm sạch

Mở **aurora_bank → Query Tool → Open File** và chọn [01_source_validation.sql](../SQL/03_data_cleaning/01_source_validation.sql). Dùng tab mới, chọn từng khối đánh số rồi nhấn F5. Riêng câu 5 chọn cả hai lệnh. Không sửa bảng nguồn.

Mục tiêu là kiểm tra các mốc có thay đổi từ [Data Quality Report](04_7_data_quality_report.md) và lưu số liệu trước biến đổi. Các số dưới đây áp dụng cho bản CSV hiện tại. Khớp các mốc tổng hợp chưa chứng minh mọi ô giống hệt nguồn.

## 1. Đúng database và đủ bảng nguồn

Tránh chạy nhầm database hoặc dùng view thay bảng gốc.

```sql
SELECT current_database() AS db, table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
  AND table_name IN ('users_data', 'cards_data', 'transactions_data', 'mcc_codes')
ORDER BY table_name;
```

**Cách đọc** — 4 dòng, mỗi dòng có db = aurora_bank. Nếu thiếu, kiểm tra kết nối, schema public và quyền đọc trước khi chạy tiếp.

## 2. Đếm dòng và khóa

UNION ALL xếp bốn kết quả thành bốn dòng. COUNT(*) đếm mọi dòng, COUNT(DISTINCT ...) đếm mã khác nhau và bỏ NULL.

```sql
SELECT 'users_data' AS bang, COUNT(*) AS so_dong, COUNT(DISTINCT id) AS so_ma
FROM public.users_data
UNION ALL
SELECT 'cards_data', COUNT(*), COUNT(DISTINCT id)
FROM public.cards_data
UNION ALL
SELECT 'transactions_data', COUNT(*), COUNT(DISTINCT id)
FROM public.transactions_data
UNION ALL
SELECT 'mcc_codes', COUNT(*), COUNT(DISTINCT mcc_id)
FROM public.mcc_codes;
```

**Cách đọc** — Hai cột bằng nhau và khớp lần lượt 2.000, 6.146, 157.224 và 109 theo tên bảng. Nếu hai cột bằng nhau nhưng cùng thấp hơn mốc, vẫn phải kiểm tra bản nhập.

## 3. Kiểm tra tiền và tọa độ của khách

FILTER chỉ đếm dòng thỏa điều kiện. TRIM bỏ khoảng trắng hai đầu, ~ kiểm tra mẫu. Mẫu tiền yêu cầu ký hiệu $ rồi đến các chữ số theo đúng bản CSV hiện có. Mẫu tọa độ cho phép dấu và phần thập phân.

```sql
SELECT
    COUNT(*) FILTER (WHERE TRIM(per_capita_income) ~ '^[$][0-9]+$') AS thu_nhap_dau_nguoi,
    COUNT(*) FILTER (WHERE TRIM(yearly_income) ~ '^[$][0-9]+$') AS thu_nhap_nam,
    COUNT(*) FILTER (WHERE TRIM(total_debt) ~ '^[$][0-9]+$') AS tong_no,
    COUNT(*) FILTER (WHERE TRIM(latitude) ~ '^[+-]?[0-9]+([.][0-9]+)?$') AS vi_do_dang_so,
    COUNT(*) FILTER (WHERE TRIM(longitude) ~ '^[+-]?[0-9]+([.][0-9]+)?$') AS kinh_do_dang_so
FROM public.users_data;
```

**Cách đọc** — Ba cột đầu đều 2.000. Vĩ độ 1.955, kinh độ 2.000. Chênh 45 vĩ độ đã biết là đúng mốc. Ở 5.2 mới kiểm miền và trả NULL riêng cho tọa độ sai. Nếu xuất hiện tiền có phần lẻ, xem lại mẫu trước khi đổi kiểu.

## 4. Kiểm tra hạn mức và tháng trên thẻ

Xác nhận có thể chuyển kiểu theo quy tắc đã thống nhất. Dấu | biểu thị các lựa chọn tháng, {2} yêu cầu hai chữ số năm.

```sql
SELECT
    COUNT(*) FILTER (WHERE TRIM(credit_limit) ~ '^[$][0-9]+$') AS han_muc_dung_mau,
    COUNT(*) FILTER (WHERE TRIM(credit_limit) = '$0') AS han_muc_0,
    COUNT(*) FILTER (WHERE acct_open_date ~ '^(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)-[0-9]{2}$') AS thang_mo,
    COUNT(*) FILTER (WHERE expires ~ '^(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)-[0-9]{2}$') AS thang_het_han
FROM public.cards_data;
```

**Cách đọc** — 6.146 | 31 | 6.146 | 6.146. Hạn mức 0 vẫn đúng định dạng. Kiểm tra này chưa xác nhận thẻ còn hiệu lực.

## 5. Kiểm tra thời gian giao dịch

Chọn cả SET và SELECT trong cùng tab. MDY đọc tháng trước ngày theo CSV. SET chỉ đổi cách đọc ngày trong phiên này, đóng tab sau bài tập. CASE chỉ chuyển giá trị đọc được để tránh một dòng lỗi làm dừng cả câu.

```sql
SET DateStyle = 'ISO, MDY';

SELECT
    COUNT(*) FILTER (WHERE pg_input_is_valid("date", 'timestamp') IS NOT TRUE) AS ngay_loi,
    MIN(CASE WHEN pg_input_is_valid("date", 'timestamp') THEN "date"::timestamp::date END) AS tu_ngay,
    MAX(CASE WHEN pg_input_is_valid("date", 'timestamp') THEN "date"::timestamp::date END) AS den_ngay
FROM public.transactions_data;
```

**Cách đọc** — 0 | 2022-01-01 | 2024-10-31. MIN và MAX là hai đầu kỳ. Nếu lệch, kiểm định dạng và kỳ trích xuất. Không dùng MIN trực tiếp trên TEXT vì sẽ sắp theo chữ.

## 6. Chốt số lượt và số tiền trước làm sạch

NULLIF biến ô lỗi trống thành NULL trong phép tính. COUNT(cột) bỏ NULL. Dấu phẩy nhận diện lượt có nhiều mã lỗi. SUM giữ dấu tiền nguồn.

```sql
SELECT
    COUNT(*) - COUNT(amount) AS thieu_tien,
    COUNT(NULLIF(TRIM(errors), '')) AS luot_loi,
    COUNT(*) FILTER (WHERE errors LIKE '%,%') AS nhieu_loi,
    SUM(amount) AS tong_goc,
    SUM(amount) FILTER (WHERE amount > 0 AND NULLIF(TRIM(errors), '') IS NULL) AS chi,
    SUM(amount) FILTER (WHERE amount < 0 AND NULLIF(TRIM(errors), '') IS NULL) AS hoan_co_dau,
    SUM(amount) FILTER (WHERE NULLIF(TRIM(errors), '') IS NULL) AS rong
FROM public.transactions_data;
```

**Cách đọc** — 0 | 2.738 | 18 | 6.874.483,49 | 7.533.887,55 | −827.183,00 | 6.706.704,55. Chi cộng hoàn có dấu phải bằng ròng. Tổng gốc gồm cả lượt lỗi. Không trừ số âm lần nữa.

## 7. Ghép đủ bốn bảng

LEFT JOIN giữ mọi lượt, kể cả lượt không ghép được. Ghép cả mã thẻ và mã chủ để phát hiện sai chủ. So số dòng, mã và tiền để phát hiện nhân bản.

```sql
SELECT
    COUNT(*) AS so_dong,
    COUNT(DISTINCT t.id) AS so_id,
    COUNT(DISTINCT t.client_id) AS so_khach,
    COUNT(DISTINCT t.card_id) AS so_the,
    COUNT(DISTINCT t.mcc) AS so_mcc,
    COUNT(*) - COUNT(u.id) AS thieu_khach,
    COUNT(*) - COUNT(c.id) AS thieu_the_dung_chu,
    COUNT(*) - COUNT(m.mcc_id) AS thieu_mcc,
    SUM(t.amount) AS tong_sau_ghep
FROM public.transactions_data t
LEFT JOIN public.users_data u ON u.id = t.client_id
LEFT JOIN public.cards_data c ON c.id = t.card_id AND c.client_id = t.client_id
LEFT JOIN public.mcc_codes m ON m.mcc_id = t.mcc;
```

**Cách đọc** — 157.224 dòng và 157.224 ID. Có 303 khách, 896 thẻ, 109 MCC. Ba cột thiếu đều 0. Tổng sau ghép bằng tổng gốc câu 6. Nếu sai, kiểm lần lượt từng JOIN. Không dùng DISTINCT để che lỗi nhân dòng.

## Kết thúc 5.1

Ghi ngày chạy, tên database, số câu, số thực tế và chênh lệch. Có thể dùng Save Results trong pgAdmin để lưu kết quả từng khối. Nếu cả 7 khớp, chuyển sang 5.2. Nếu lệch, kiểm tra lại nguồn trước khi biến đổi phần liên quan. Không sửa dữ liệu để ép khớp số cũ.
