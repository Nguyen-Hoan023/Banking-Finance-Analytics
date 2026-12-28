# 08 · Triển khai Star Schema cho Aurora Bank

**Mục tiêu** — 5 view trong public, gồm cả lịch PostgreSQL, 4 quan hệ một chiều. Mỗi lượt thử vẫn là một dòng. [Xem từ điển 44 cột và sơ đồ](08_star_schema_design.md).

| Thứ tự | Tệp | Nơi chạy | Dấu hiệu hoàn tất |
|---|---|---|---|
| 1 | [00_preflight.sql](../SQL/06_data_modeling/00_preflight.sql) | pgAdmin | 5 READY cho lần đầu |
| 2 | [01_create_views.sql](../SQL/06_data_modeling/01_create_views.sql) | pgAdmin | COMMIT, 5 view |
| 3 | [02_validate_views.sql](../SQL/06_data_modeling/02_validate_views.sql) | Tab pgAdmin mới | 38 PASS |
| 4 | Import 5 view và đánh dấu DimDate | Power BI Desktop | 1.096 ngày |
| 5 | [08_check_model.dax](../PowerBI/08_check_model.dax) | Power BI sau khi nối bảng | 9 measure kiểm tra |
| 6 | [03_check_filters.sql](../SQL/06_data_modeling/03_check_filters.sql) | pgAdmin | 5 nhóm điểm khớp Matrix |

## 08.2 · PostgreSQL

### Chuẩn bị

Trong pgAdmin 4, vào Servers → PostgreSQL → Databases → aurora_bank → Query Tool. Dùng tab mới để tránh COMMIT nhầm công việc khác. Giữ Auto commit bật. Chọn Open File, mở từng file .sql, bỏ vùng bôi đen rồi nhấn F5 để chạy trọn file. Chỉ file 01 thay đổi danh mục database, bằng cách tạo năm view. Không cần import lại CSV hay chạy lại cleaning.

**Chạy 00.** Kiểm tra cột db, số dòng và tên đích. File này kiểm tra sơ bộ, không kiểm tra từng kiểu dữ liệu. Nếu báo thiếu bảng, kiểm tra lại server, database, schema public và quyền SELECT. Nếu sai số dòng, xác minh có thay đổi kỳ dữ liệu hay thiếu dữ liệu trước khi tiếp tục.

- 5 READY → chạy 01. Dòng calendar (derived) tính trước số ngày từ đầu năm nhỏ nhất tới hết năm lớn nhất của transaction_datetime, không đòi hỏi có sẵn dim_date.
- 4 VIEW EXISTS đúng định nghĩa A–D và chỉ dim_date READY → trong file 01, chỉ bôi đen từ CREATE VIEW public.dim_date AS đến hết FROM calendar; rồi F5 với Auto commit bật trên aurora_bank. Mở tab mới kiểm tra bằng 00 và 02. Không chạy lại cả 01.
- 5 VIEW EXISTS → xem định nghĩa hiện có trong Properties → SQL hoặc dùng truy vấn dưới. Nếu đúng mục đích, bỏ qua 01 và chạy 02.
- Trạng thái lẫn lộn hoặc NAME IN USE → xác định đối tượng đang dùng tên đó. Không xóa tự động. Nếu các view cũ đúng định nghĩa, chạy riêng các câu CREATE VIEW còn thiếu, mỗi câu từ CREATE đến dấu chấm phẩy trong đúng database, sau đó chạy lại 00 và 02.

```sql
SELECT viewname, definition
FROM pg_views
WHERE schemaname = 'public'
  AND viewname IN ('dim_customer', 'dim_card', 'dim_mcc', 'fact_transaction', 'dim_date')
ORDER BY viewname;
```

### Chạy 01 · Đọc trước khi tạo

Muốn xem trước một khối A–D, chọn từ SELECT đến hết FROM của khối đó. Với E, chọn từ WITH bounds đến hết FROM calendar và chạy trong tab riêng. Có thể thêm LIMIT 10 trước dấu chấm phẩy để xem mẫu. Khi tạo thật, chạy toàn bộ file 01 nguyên bản.

| Khối | SQL chính | Lý do |
|---|---|---|
| A · dim_customer | id AS client_id, chọn 9 cột | Giữ đủ 2.000 hồ sơ. Dùng lại tuổi, nhóm điểm và tỷ số nợ đã kiểm tra. |
| B · dim_card | id AS card_id, chọn 9 cột | Giữ đủ 6.146 thẻ kể cả không giao dịch. Mỗi thẻ đóng góp hạn mức một lần. Giữ client_id để tính theo chủ thẻ. |
| C · dim_mcc | Chọn 3 cột theo mcc_id | Có 109 mã nhưng chỉ 108 tên. Hiển thị bằng mcc_label. |
| D · fact_transaction | id AS transaction_id và transaction_datetime::date AS transaction_date | 17 cột. Ngày phục vụ quan hệ, thời điểm phục vụ phân tích chuỗi lượt. Giữ lỗi, tiền âm, số 0 và sau hạn. |
| E · dim_date | Tính mốc từ transactions_data và sinh đủ lịch | 6 cột. Mỗi ngày chỉ xuất hiện một lần, kể cả ngày không có giao dịch. |
 
### Đọc khối E · Từ thời điểm giao dịch đến bảng lịch

1. CTE bounds tìm mốc sớm nhất và muộn nhất bằng MIN, MAX. DATE_TRUNC('year', ...) đưa cả hai về đầu năm. Cộng một năm rồi trừ một ngày ở mốc cuối để lấy 31/12, kể cả năm nhuận.
2. CTE calendar tạo chuỗi cách nhau một ngày bằng GENERATE_SERIES. Ép sang date để khóa cùng kiểu với fact_transaction.transaction_date. SELECT DISTINCT ngày giao dịch có thể bỏ sót ngày không có log.
3. EXTRACT trả về năm, quý và tháng. ::int chuyển thành số nguyên, || nối nhãn Q1 hoặc Tháng 1. TO_CHAR tạo nhãn YYYY-MM, sắp chữ cũng đúng thứ tự thời gian.
4. View lấy giới hạn theo dữ liệu, không dùng ngày hiện tại của máy. Khi nguồn có năm mới, kiểm tra ngày mới hợp lệ, điều chỉnh mốc đối soát và lọc kỳ báo cáo, sau đó Refresh. Nếu nguồn rỗng, lịch cũng rỗng.

Sau khi tạo xong có thể xem nhanh kết quả tại ranh giới năm nhuận và ngày cuối lịch.

```sql
SELECT date, year, quarter, month_number, month_name, year_month
FROM public.dim_date
WHERE date IN (DATE '2024-02-29', DATE '2024-10-31', DATE '2024-12-31')
ORDER BY date;
```

CREATE VIEW đặt tên cho một SELECT. AS đổi tên ở đầu ra. Không dùng SELECT * để tránh tự ý đưa trường ngoài danh sách vào mô hình khi sửa script. Không JOIN, GROUP BY hoặc DISTINCT lúc tạo view vì bốn bảng đã đúng cấp dữ liệu. Không sao chép số tiền sang dimension hoặc đưa hạn mức vào mỗi lượt.

BEGIN và COMMIT gom cả năm lệnh vào một giao dịch. Khối DO kiểm tra database, lock_timeout tránh chờ khóa quá lâu. Dùng CREATE VIEW để phát hiện trùng tên. File có COMMIT ở cuối, không chạy COMMIT thêm. Nếu báo lỗi, đọc lỗi đầu tiên trong Messages. Khi tab còn ở trạng thái giao dịch lỗi, chạy riêng lệnh sau trong chính tab đó.

```sql
ROLLBACK;
```

Sau khi thành công, nhấp phải Schemas → public → Views → Refresh. Mở **Query Tool mới** và chạy 00 lại. Năm VIEW EXISTS xác nhận phiên khác nhìn thấy các view đã lưu trên cùng server và database.

### Chạy 02 · Đọc kết quả

Mỗi dòng so expected với actual. Mốc áp dụng cho dữ liệu 01/2022–10/2024. Với bản mới, phân biệt thay đổi nghiệp vụ và lỗi dữ liệu trước khi chỉnh mốc.

| Nhóm | Kiểm tra | Nếu CHECK |
|---|---|---|
| 00–02 | Database, 44 cột SQL, trường nhạy cảm đã biết | Xem lại danh sách cột và database. |
| U, C, M | Khóa duy nhất, hồ sơ, chủ thẻ, nhãn MCC | Kiểm tra cột ID, dữ liệu trùng, điều kiện lọc ngoài ý muốn. |
| D | 1.096 ngày duy nhất, liên tục, 36 tháng lịch, có 29/02/2024 | Kiểm tra mốc min/max, kiểu date, bước nhảy và ngày nhuận. J07 phải bằng 0. |
| F | Lượt, ngày, chi, số khách và thẻ có log | Kiểm tra cột ngày, dấu tiền, cờ lỗi và phạm vi thời gian. |
| J | Số dòng và tiền sau khi ghép | Kiểm tra khóa ngoại, chủ thẻ, ngày và MCC. Ghép sai có thể làm nhân tiền dù tổng trước JOIN đúng. |

COUNT(DISTINCT ...) đối chiếu khóa duy nhất với tổng số dòng. LEFT JOIN giữ các lượt thiếu đối tượng để đếm. FILTER chỉ giới hạn phép tính đang xét. Mỗi phần WITH trong file 02 trả một dòng tổng hợp, CROSS JOIN LATERAL (VALUES ...) trình bày các số đã tính thành 38 dòng. Chỉ chạy toàn bộ câu lệnh này.

## 08.3 · Nạp Power BI Desktop

1. Tạo báo cáo trống. Có thể tắt Auto date/time cho file này để dùng một lịch chung.
2. Home → Get data → PostgreSQL database. Dùng đúng host và port của pgAdmin, ví dụ localhost:5432 nếu cài mặc định. Database là aurora_bank. Chọn Import và đăng nhập bằng tài khoản được phép đọc view.
3. Trong Navigator, chỉ chọn public.dim_customer, public.dim_card, public.dim_mcc, public.fact_transaction, public.dim_date. Chọn Transform Data. Đổi tên tương ứng thành **DimCustomer, DimCard, DimMCC, FactTransaction, DimDate**.
4. Đặt ID số là Whole Number, mcc và mcc_id là Text, tiền là Fixed decimal number, debt_to_annual_income là Decimal number rồi định dạng % một lần. Dùng Date cho DimDate[date], transaction_date, expires, acct_open_date. Giữ transaction_datetime là Date/Time. Cờ là True/False. Chọn Close & Apply.

Chỉ cấp tài khoản báo cáo quyền đọc cần thiết khi đưa vào sử dụng. Ẩn cột trong giao diện không thay thế quyền truy cập. Không đưa thông tin kết nối bí mật vào SQL hoặc tài liệu. [Hướng dẫn kết nối PostgreSQL của Microsoft](https://learn.microsoft.com/en-us/power-query/connectors/postgresql).

## 08.4 · Thiết lập DimDate đã nạp

Dùng public.dim_date vừa nạp và đổi tên thành DimDate. Bỏ qua file DAX tạo lịch cũ. Nếu đã có lịch DAX đang được sử dụng, kiểm tra các measure, quan hệ và visual phụ thuộc trước khi chuyển. Tránh dùng hai lịch cho cùng vai trò ngày giao dịch.

- Đặt DimDate[date] kiểu Date, Table tools → Mark as date table → chọn cột date. Nếu dùng giao diện lịch mới, tìm trong Calendar options. [Hướng dẫn bảng ngày](https://learn.microsoft.com/en-us/power-bi/transform-model/desktop-date-tables).
- Chọn month_name → Sort by column → month_number. Tạo hierarchy year → quarter → month_name → date. Dùng year_month trên trục nhiều năm.
- Lịch đủ 01/01/2022–31/12/2024. Giới hạn ngày hiển thị của báo cáo đến 31/10/2024 cho bản này, cập nhật giới hạn khi có kỳ mới. Không diễn giải hai tháng sau đó là chi bằng 0.

## 08.5–08.6 · Model view

Trong Manage relationships, kiểm tra các quan hệ tự nhận diện. Đảm bảo chỉ có bốn quan hệ hoạt động dưới đây. Chọn Single, hướng lọc từ 1 sang *. Nếu mở hộp thoại từ fact trước, Power BI sẽ hiển thị Many to one (*:1).

| Phía 1 | Phía * |
|---|---|
| DimCustomer[client_id] | FactTransaction[client_id] |
| DimCard[card_id] | FactTransaction[card_id] |
| DimMCC[mcc_id] | FactTransaction[mcc] |
| DimDate[date] | FactTransaction[transaction_date] |

Không tạo đường DimCustomer → DimCard hay nối lịch với tháng mở thẻ trong bản này. Nếu Power BI gợi ý nhiều–nhiều, kiểm tra lại cột và phía duy nhất. Đặt Don't summarize cho ID, năm, tuổi, điểm và tỷ số. Ẩn khóa kỹ thuật sau khi kiểm tra. Giữ trường nhãn, phân khúc và ngày để lọc báo cáo.

## 08.7 · Đối chiếu SQL và Power BI

Tạo trang kiểm tra tạm. Trong [08_check_model.dax](../PowerBI/08_check_model.dax), mỗi khối là một công thức riêng, chọn Modeling → New measure từng lần. Tạo Attempts trước Error Attempts. Nếu cài đặt DAX dùng dấu phân cách theo vùng, đổi dấu phân cách đối số cho phù hợp.

1. Không lọc phân khúc. Kiểm tra Customers 2.000, Cards 6.146, Customers With Logs 303, Cards With Logs 896, Attempts 157.224, Error Attempts 2.738, Gross Spending 7.533.887,55 và Net Spending 6.706.704,55 USD.
2. Chọn DimDate[year_month] = 2024-10. Gross Spending phải là 230.124,77 USD. Tổng hồ sơ và danh mục thẻ giữ nguyên vì không có lịch sử danh mục từng tháng.
3. Bỏ lọc tháng, chọn DimMCC[is_money_transfer] = False. Gross Spending phải là 6.958.147,55 USD. Sau đó bỏ lọc MCC.
4. Chạy [03_check_filters.sql](../SQL/06_data_modeling/03_check_filters.sql). Trong Power BI tạo Matrix, Rows = DimCustomer[credit_score_bucket], Values = sáu measure đầu trong file DAX. So từng hàng với SQL. Tắt Display units tự động nếu số bị rút gọn.

Ví dụ nghiệm thu nhóm Good trên bản thử PostgreSQL 18 có 931 hồ sơ, 2.984 thẻ mọi loại, hạn mức riêng Credit 11.420.300 USD, 158 khách có log, 83.493 lượt và chi dương 4.119.122,38 USD. Không dùng tổng hạn mức mọi loại C04 để kiểm tra measure chỉ tính Credit.

Nếu số thẻ lặp lại 6.146 ở mọi nhóm, kiểm tra [TREATAS](https://learn.microsoft.com/en-us/dax/treatas-function-dax). Hàm này truyền danh sách mã khách của nhóm sang DimCard trong hai phép tính Cards và Credit Limit Recorded. KEEPFILTERS giữ giao của bộ lọc với lựa chọn hiện có. SQL 03 tính riêng danh mục thẻ và giao dịch theo khách trước khi nối nên một thẻ không bị cộng lặp theo số lượt.

## Khi mở rộng

- Chỉ thêm dòng dữ liệu vào nguồn đã chuẩn hóa → kiểm tra chất lượng nguồn, chạy lại đối soát cho kỳ mới, Refresh trong Power BI. Không chạy lại 01.
- Thêm cột vào view do dự án quản lý → kiểm tra định nghĩa và phụ thuộc, tạo file thay đổi riêng với CREATE OR REPLACE VIEW, giữ tên, thứ tự, kiểu cột cũ và thêm cột mới ở cuối. Cập nhật kiểm tra số cột, Power Query và từ điển.
- Đổi tên, bỏ cột hoặc đổi cấp dữ liệu → thử bằng view phiên bản mới trước khi chuyển báo cáo. Không xóa dây chuyền các đối tượng đang dùng.
- Lưu báo cáo sau khi kiểm tra. SQL kiểm thử được trên PostgreSQL 18 tạm bằng CSV dự án. Cần xác nhận lại 38 dòng trên máy đang triển khai và các measure trên Power BI Desktop.
