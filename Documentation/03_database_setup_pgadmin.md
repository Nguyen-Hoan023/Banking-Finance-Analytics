# Aurora Bank | Tạo database và nhập 4 CSV bằng pgAdmin 4

**Kết quả cần đạt** là database `aurora_bank` có 4 bảng trong schema `public`, đúng khóa và đúng số dòng, với 17 phép đối soát đều báo `OK`. Hướng dẫn dành cho pgAdmin 4 Desktop trên Windows. PostgreSQL 18 và pgAdmin 4 v9.12 đã có trên máy. Đã kiểm thử trên PostgreSQL 18.3 tạm với dữ liệu che 5 trường nhạy cảm. Chưa thay đổi database của bạn.

## 1. Kiểm tra bốn tệp trước khi mở pgAdmin

Thư mục dự án là `D:\Banking-Finance Analytics`. Dùng đúng bốn tệp dưới đây, theo thứ tự từ trên xuống. Các tệp có tên kết thúc bằng `dictionary.csv` chỉ dùng để tra cứu.

| Thứ tự và bảng | Tệp tương ứng tính từ thư mục dự án | Số cột | Dòng dữ liệu |
|---|---|---:|---:|
| 1 · users_data | [Raw data/users_data.xlsx - users_data.csv](../Raw%20data/users_data.xlsx%20-%20users_data.csv) | 14 | 2.000 |
| 2 · mcc_codes | [Raw data/mcc_codes.xlsx - mcc_codes.csv](../Raw%20data/mcc_codes.xlsx%20-%20mcc_codes.csv) | 2 | 109 |
| 3 · cards_data | [Raw data/cards_data.xlsx - cards_data.csv](../Raw%20data/cards_data.xlsx%20-%20cards_data.csv) | 12 | 6.146 |
| 4 · transactions_data | [Raw data/transactions_data.xlsx - transactions_data.csv](../Raw%20data/transactions_data.xlsx%20-%20transactions_data.csv) | 12 | 157.224 |

Dùng nguyên bốn CSV trong `Raw data`. Bỏ qua thư mục `Import` và script `00_prepare_csv.py` của phương án cũ. Không mở rồi lưu lại bằng Excel. Trong bước nhập, Header = Yes bỏ qua dòng tiêu đề và các trường được đọc theo vị trí.

**Nếu chưa tạo bảng**, làm theo mục 2–5. Nếu bạn đã chạy bản SQL cũ, kiểm tra số cột trong **public → Tables → tên bảng → Columns** trước khi nhập.

- Nếu bảng khách có 11 cột và bảng thẻ có 10 cột, cả bốn bảng cũ đã tạo và đều trống, có thể chạy [optional_keep_empty_tables.sql](../SQL/01_database_setup/optional_keep_empty_tables.sql) một lần trong `aurora_bank`. Script chuyển bốn bảng trống sang `previous_empty_setup`. Tiếp theo chạy bản `01_create_tables.sql` mới. Không chỉ thêm cột vào cuối vì thứ tự cột CSV khác.
- Nếu bảng cũ đã có dữ liệu, giữ nguyên và kiểm tra phần đã nhập trước khi quyết định chuyển đổi. Script tùy chọn sẽ dừng nếu có dữ liệu. Không nhập chồng hoặc xóa bảng.
- Nếu đã có đủ cột và đúng thứ tự theo bản SQL mới, bỏ qua tạo bảng. Chỉ nạp vào bảng trống.

**Phạm vi sử dụng** — hướng dẫn nhập đầy đủ dành cho bộ dữ liệu thực hành giả lập. Nếu chưa xác định nguồn gốc thông tin thẻ, xác minh với nơi cung cấp trước khi lưu CVV và số thẻ. Giới hạn quyền đọc bảng gốc. Loại số thẻ, CVV, địa chỉ và tọa độ nhà khỏi các view cấp cho Power BI và tệp chia sẻ.

## 2. Kết nối máy chủ

1. Mở **Start → pgAdmin 4**. Mở rộng **Servers** trong Object Explorer bên trái.
2. Nếu đã thấy **PostgreSQL 18** hoặc máy chủ cục bộ tương ứng, nhấp đúp để kết nối. Kiểm tra **Properties → Connection** khi chưa chắc máy chủ nào.
3. Nếu chưa có, nhấp phải **Servers → Register → Server…**. Trong **General**, đặt Name là `PostgreSQL 18 Local`. Đây là tên hiển thị.
4. Trong **Connection**, nhập Host name/address `127.0.0.1`, Port `5432`, Maintenance database `postgres`, Username là tài khoản cục bộ có quyền tạo database, thường là `postgres`. Nhập mật khẩu tài khoản do bạn đặt lúc cài PostgreSQL rồi chọn **Save**. Không đưa mật khẩu vào file SQL.

Nếu pgAdmin hỏi Master Password, đây là mật khẩu của pgAdmin để bảo vệ thông tin kết nối đã lưu. Mật khẩu tài khoản PostgreSQL được dùng khi kết nối server. [Hướng dẫn đăng ký server](https://www.pgadmin.org/docs/pgadmin4/latest/server_dialog.html).

## 3. Tạo database

1. Trong server cục bộ, nhấp phải **Databases → Create → Database…**.
2. Tại **General**, nhập Database `aurora_bank`. Giữ Owner là tài khoản hiện tại có quyền tạo bảng. Nếu đang dùng tài khoản cục bộ `postgres` cho bài thực hành, có thể giữ mặc định.
3. Tại **Definition**, kiểm tra Encoding `UTF8`. Giữ mặc định các mục template, tablespace và locale.
4. Bấm **Save**. Nếu chưa thấy tên mới, nhấp phải **Databases → Refresh**.
5. Nhấp phải chính **aurora_bank → Query Tool**. Nhập câu sau và nhấn **F5** hoặc nút **Execute Script**.

```sql
SELECT current_database(), current_user, inet_server_addr(), inet_server_port();
```

Đảm bảo database là `aurora_bank`, địa chỉ máy cục bộ và cổng 5432. Nếu đã có database cùng tên, kiểm tra các bảng hiện hữu trước khi tiếp tục. Không xóa database cũ. [Hộp thoại tạo database](https://www.pgadmin.org/docs/pgadmin4/latest/database_dialog.html).

## 4. Hiểu thiết kế và tạo bảng

**Key** là cột dùng để nhận diện hoặc tham chiếu một bản ghi. Một khách có thể có nhiều thẻ. Một thẻ có thể có nhiều giao dịch. Một mã MCC có thể xuất hiện trong nhiều giao dịch. Mỗi giao dịch lưu cả mã khách và mã thẻ.

| Bảng | Một dòng | Khóa chính | Tham chiếu |
|---|---|---|---|
| users_data | Một khách | id | Không có |
| mcc_codes | Một danh mục merchant | mcc_id | Không có |
| cards_data | Một mã thẻ | id | client_id → users_data.id |
| transactions_data | Một lượt giao dịch | id | client_id → users_data.id, mcc → mcc_codes.mcc_id, cặp (card_id, client_id) → cards_data.(id, client_id) |

Khóa ngoại ghép ngăn trường hợp cả mã thẻ và mã khách đều có thật nhưng thẻ thuộc khách khác. Cặp tham chiếu được khai báo `UNIQUE` bên bảng thẻ. Các mã ID do nguồn cấp, có cả ID bằng 0. Không tự tạo lại ID theo số thứ tự nhập. Các ràng buộc này phù hợp với bản CSV đã kiểm tra trước. Đây là bốn bảng phục vụ SQL. Mô hình sao trong Power BI được thiết kế ở giai đoạn sau.

| Kiểu nhập | Trường | Lý do |
|---|---|---|
| `text` | address, latitude, longitude | Giữ chuỗi nguồn. Có 45 vĩ độ dạng ngày. Kiểm tra riêng trước khi ép kiểu |
| `text` | card_number, cvv | Giữ mã đúng như CSV, kể cả số 0 đầu nếu có. Không dùng làm khóa nối |
| `integer`, `bigint` | ID khách, thẻ, merchant dùng integer. ID giao dịch dùng bigint | Giữ mã gốc. Chọn bigint để dự phòng số giao dịch lớn hơn |
| `smallint` | Tuổi, năm/tháng sinh, điểm, số thẻ, năm đổi PIN | Số nguyên nhỏ theo phạm vi quan sát |
| `numeric(18,2)` | amount | Tệp có tối đa 2 số lẻ. Giữ chính xác cả khoản âm và 0 |
| `boolean` | has_chip | Nguồn có YES và NO, PostgreSQL đọc được trực tiếp |
| `text` | MCC, ZIP, use_chip, tên, nhóm, địa lý và errors | Mã có thể có số 0 đầu. Kênh có 3 giá trị. Một ô lỗi có thể chứa dấu phẩy |
| `text` → `numeric(18,2)` khi chuẩn hóa | per_capita_income, yearly_income, total_debt, credit_limit | Có ký hiệu `$`. Giữ dạng gốc để kiểm tra trước khi bỏ ký hiệu |
| `text` → `timestamp without time zone` khi chuẩn hóa | transactions_data."date" | Nguồn dùng tháng/ngày/năm hai chữ số, không ghi múi giờ. Giữ chuỗi gốc để tránh đảo tháng và ngày khi Import |
| `text` → tháng khi chuẩn hóa | acct_open_date, expires | Dạng `Sep-02` chỉ có tháng và năm. Nếu dùng ngày đầu tháng trong phép tính, đó là mốc quy ước |

**Thao tác tạo bảng**

1. Tại Query Tool của `aurora_bank`, mở biểu tượng thư mục **Open File** và chọn [01_create_tables.sql](../SQL/01_database_setup/01_create_tables.sql) trong `SQL\01_database_setup`.
2. Không bôi đen riêng lẻ từng câu. Nhấn **F5** chạy toàn bộ tệp một lần. Tệp kiểm tra tên database và tạo 4 bảng trong một transaction. Nếu có lỗi, kiểm tra **Messages**. Khi tab báo giao dịch bị hủy, chạy riêng `ROLLBACK;` trước khi sửa và chạy lại.
3. Mở **aurora_bank → Schemas → public → Tables**, nhấp phải **Tables → Refresh**. Kiểm tra có đủ 4 bảng. Mở từng bảng → **Columns** để xem thứ tự. [Tài liệu Query Tool](https://www.pgadmin.org/docs/pgadmin4/latest/query_tool.html).

## 5. Import dữ liệu qua giao diện

Thực hiện lần đầu với **users_data**.

1. Nhấp phải tên bảng **users_data → Import/Export Data…**.
2. Trong **General**, chọn **Import**. Dùng nút duyệt file ở **Filename** và trỏ đến `D:\Banking-Finance Analytics\Raw data\users_data.xlsx - users_data.csv`.
3. Dùng cấu hình dưới đây cho cả 4 lần nhập.

| Tab | Trường | Giá trị |
|---|---|---|
| General | Format, Encoding | csv, UTF8 |
| General | On Error nếu có | stop. Không bỏ qua dòng lỗi |
| Options | Header | Yes |
| Options | Delimiter | Dấu phẩy `,` |
| Options | Quote, Escape | Cả hai là dấu nháy kép `"` |
| Options | NULL String, Default String | Để trống theo mặc định. Không nhập chữ NULL |
| Options | Freeze | No |
| Columns | Columns to import | Giữ toàn bộ cột đúng thứ tự của bảng. Không bật ép NULL hay NOT NULL |

4. Nhấn **OK**. Chờ thông báo thành công, mở **View Processes** để xem chi tiết. Có thể kiểm ngay bằng `SELECT count(*) FROM public.users_data;` trong Query Tool. Kết quả cần là 2.000.
5. Lặp lại với **mcc_codes**, **cards_data**, cuối cùng **transactions_data** theo bảng ở mục 1. Mỗi lần phải chọn đúng bảng và đổi Filename. Chờ các bảng cha thành công trước khi nhập bảng con. Không nhập lại bảng đã đủ dòng.

Ví dụ, trường lỗi chứa `Bad PIN,Insufficient Balance` phải vào một ô duy nhất. Hai dấu nháy kép bao chuỗi trong CSV giúp phân biệt dấu phẩy bên trong ô và dấu phân cột. [Hướng dẫn Import/Export Data](https://www.pgadmin.org/docs/pgadmin4/latest/import_export_data.html).

## 6. Xác nhận kết quả

Mở Query Tool tại `aurora_bank`, mở [02_validate_import.sql](../SQL/01_database_setup/02_validate_import.sql) và nhấn **F5**. Xem tab **Data Output**. Mỗi dòng hiển thị nội dung, kết quả mong đợi, kết quả thực tế và trạng thái.

- Đạt khi **17/17 dòng là OK**. Tệp kiểm đúng database, số dòng, phạm vi khách, thẻ, MCC, lỗi, thời gian và tổng tiền có dấu.
- 303 khách và 896 thẻ có log. 2.738 lượt có lỗi, trong đó 18 lượt nhiều mã. Kỳ từ 01/01/2022 đến 31/10/2024.
- Tổng kiểm soát `6874483.49` gồm tất cả số tiền có dấu, kể cả các lượt lỗi. Đây là số để đối chiếu nhập liệu. Khi phân tích chi tiêu cần áp dụng quy tắc khác.
- Kiểm tra 15–17 chỉ hiển thị số đếm. Mốc 45 vĩ độ không phải số là đặc điểm của tệp hiện tại. Kết quả OK ở đây xác nhận số lượng khớp nguồn, chưa xác nhận tọa độ chính xác.
- Khi có **CHECK**, so cột actual và expected, xem tiến trình của bảng liên quan. Không tự sửa dòng hoặc tắt ràng buộc chỉ để đạt số mong đợi.

### Bài tập đọc thử kiểu dữ liệu sau khi nạp

Trong một tab mới, thử câu sau để thấy cách đọc chuỗi ngày theo thứ tự MDY. Truy vấn chỉ hiển thị mẫu và không thay đổi bảng.

```sql
SET DateStyle = 'ISO, MDY';
SELECT "date" AS source_time, "date"::timestamp AS transaction_time,
       amount, use_chip, errors
FROM public.transactions_data
ORDER BY id
LIMIT 5;
```

Khi muốn kiểm tra sâu hơn, dùng [14 truy vấn profiling](../SQL/02_data_profiling/01_profile_aurora.sql). Trong Query Tool có thể chạy phần `BEGIN READ ONLY` và `SET LOCAL` trước, sau đó bôi đen từng câu SELECT hoặc cả khối WITH … SELECT và nhấn F5. Kết thúc bằng `COMMIT;` hoặc `ROLLBACK;`. Đây là bộ kiểm tra chất lượng khác với 17 dòng xác nhận nhập liệu.

## 7. Xử lý lỗi thường gặp

| Thông báo | Kiểm tra trước |
|---|---|
| password authentication failed | Kiểm tài khoản và mật khẩu PostgreSQL, đúng máy và cổng. Không gửi mật khẩu trong chat |
| relation already exists hoặc duplicate key | Kiểm tra database, cấu trúc và số dòng. Có thể đã tạo bảng hoặc nhập thành công ở lần trước |
| invalid input syntax hoặc extra data after last expected column | Kiểm tra Header, Delimiter, Quote, Escape. Chọn đúng CSV trong Raw data và đối chiếu số cột ở mục 1. Không dùng tệp dictionary |
| violates foreign key constraint | Kiểm bảng cha đã nhập thành công và mã tham chiếu có tồn tại. Không tắt khóa ngoại |
| current transaction is aborted | Đọc lỗi đầu tiên trong Messages. Chạy riêng ROLLBACK ở tab đó nếu còn giao dịch lỗi |
| could not open file hoặc permission denied | Xem View Processes, kiểm tra tài khoản chạy pgAdmin Desktop đọc được tệp và đường dẫn không bị đổi. Dùng hộp thoại Import thay vì chạy COPY ở Query Tool với đường dẫn máy khách |
