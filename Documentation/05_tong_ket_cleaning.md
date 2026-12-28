# Aurora Bank | Tổng kết làm sạch và chuẩn hóa bốn bảng

**Đầu ra bước 5.2–5.3** gồm bốn bảng trong schema `public` của PostgreSQL, xử lý trực tiếp bằng SQL. Giữ 40 trường nguồn về mặt nghiệp vụ, đổi kiểu 9 trường, đổi tên 2 trường (trường ngày nằm trong cả hai nhóm), bổ sung 13 trường. Tổng cộng **53 cột**. Không tạo thêm view hoặc tách dòng giao dịch trong bảng chính.

[Từ điển 53 cột dạng CSV](05_data_dictionary.csv) · [Thiết kế gốc](../SQL/01_database_setup/01_create_tables.sql) · [Data Quality Report](04_7_data_quality_report.md)

| Bảng | Mỗi dòng | Số dòng đối chiếu | Cột trước → sau | Đầu ra sử dụng |
|---|---|---:|---:|---|
| users_data | Hồ sơ khách | 2.000 | 14 → 16 | Phân khúc và đặc điểm tài chính |
| cards_data | Mã thẻ | 6.146 | 12 → 15 | Sở hữu, hạn mức và bất nhất vòng đời |
| mcc_codes | Mã ngành | 109 | 2 → 4 | Nhãn ngành và phân tích chuyển tiền |
| transactions_data | Lượt thử giao dịch | 157.224 | 12 → 18 | Giá trị, thời gian, lỗi và dấu hiệu cần rà soát |

**Mức xác nhận.** Báo cáo dựa vào file SQL, dữ liệu kiểm thử và kết quả người thực hiện cung cấp. Users đã được xác nhận khớp và lưu. Cards đã xác nhận 15 cột cùng 16 chỉ số, còn bốn biên tháng hết hạn và năm đổi PIN chưa thấy kết quả trực tiếp. MCC đã xác nhận cấu trúc, chưa nhận số liệu sau lưu. Transactions đã xác nhận 18 cột và 13/13 chỉ số. Các số ngoài phần xác nhận là mốc đối chiếu của cùng bộ CSV. Chưa truy vấn lại database chính trong lần tổng hợp này.

**Cách đọc.** “Tự tính” là cột GENERATED ALWAYS AS ... STORED. “Cập nhật qua JOIN” là giá trị chụp tại lần xử lý. Khi cột nguồn ghi text và kiểu sau vẫn là text, nội dung hoặc tên được chuẩn hóa. “Giữ nguyên” có nghĩa là giá trị trường không được biến đổi. Báo cáo chỉ dùng số tổng hợp.

## 1. users_data · [SQL đã dùng](../SQL/03_data_cleaning/02_users_in_place.sql)

Giữ toàn bộ khách kể cả hai hồ sơ trùng địa chỉ. Không sửa tuổi hay cắt ngoại lệ. Chuyển từng tọa độ độc lập, không điền vĩ độ sai bằng 0. Tỷ số nợ trên thu nhập năm không có thông tin nghĩa vụ trả nợ tháng nên không áp ngưỡng DTI 40%.

| Cột sau xử lý | Kiểu sau | Nguồn hoặc cách tạo | Xử lý và ý nghĩa | Mốc kiểm tra hoặc lưu ý |
|---|---|---|---|---|
| `id` | integer | Giữ nguyên | Khóa chính khách hàng, giữ ID 0 | 2.000 mã khác nhau |
| `current_age` | smallint | Giữ nguyên | Dùng tuổi nguồn, không tính lại theo năm giao dịch | 18–101 |
| `retirement_age` | smallint | Giữ nguyên | Tuổi nghỉ hưu khai báo, chưa xác nhận tình trạng việc làm | 50–79 |
| `birth_year` | smallint | Giữ nguyên | Năm sinh | 1918–2002 |
| `birth_month` | smallint | Giữ nguyên | Tháng sinh | 1–12 |
| `gender` | text | Giữ nguyên | Giới tính theo nguồn | 1.016 Female, 984 Male |
| `address` | text | Giữ nguyên | Không gộp hai hồ sơ chung địa chỉ | Loại khỏi báo cáo chia sẻ |
| `latitude` | numeric | text | Kiểm mẫu số và miền từ −90 đến 90, ngoài điều kiện trả NULL | 1.955 hợp lệ, 45 NULL |
| `longitude` | numeric | text | Kiểm riêng từ −180 đến 180, giữ cả khi vĩ độ sai | 2.000 hợp lệ |
| `per_capita_income` | numeric | text | Kiểm định dạng, TRIM, bỏ $ rồi ép kiểu | Tổng kiểm tra 46.283.856, 15 số 0 |
| `yearly_income` | numeric | text | Bỏ $ và ép kiểu, giữ ngoại lệ | Tổng 91.431.764, nhỏ nhất 1 |
| `total_debt` | numeric | text | Bỏ $ và ép kiểu, giữ cả nợ bằng 0 | Tổng 127.419.388, 102 số 0 |
| `credit_score` | smallint | Giữ nguyên | Điểm gốc để phân nhóm | 480–850 |
| `num_credit_cards` | smallint | Giữ nguyên | Tổng số thẻ mọi loại theo đối soát, đã ghi chú nghĩa | 1–9 thẻ mỗi khách, tổng 6.146 |
| `debt_to_annual_income` | numeric | Tự tính | total_debt / yearly_income khi thu nhập dương, còn lại NULL | 2.000 tỷ số, định dạng % một lần |
| `credit_score_bucket` | text | Tự tính | Dùng CASE theo 5 khoảng điểm, ngoài miền trả NULL | 5 nhóm, 0 thiếu |

**Nhóm điểm.** 300–579 Poor có 81 khách, 580–669 Fair có 348, 670–739 Good có 931, 740–799 Very Good có 474, 800–850 Excellent có 166.

## 2. cards_data · [SQL đã dùng](../SQL/03_data_cleaning/03_cards_in_place.sql)

Ngày 01 chỉ đại diện tháng. Giữ 5.902 thẻ có hạn ghi trước 10/2024 để đối chiếu. Không suy ra trạng thái đóng thẻ. Khi tính Q8, chỉ cộng thẻ Credit, mỗi thẻ một lần trước khi ghép giao dịch. Trong 25 chủ có thẻ Credit hạn mức 0, có 12 người tổng hạn mức 0 và 13 người vẫn có tổng dương. Dùng NULLIF cho mẫu bằng 0.

| Cột sau xử lý | Kiểu sau | Nguồn hoặc cách tạo | Xử lý và ý nghĩa | Mốc kiểm tra hoặc lưu ý |
|---|---|---|---|---|
| `id` | integer | Giữ nguyên | Khóa chính thẻ | 6.146 mã khác nhau |
| `client_id` | integer | Giữ nguyên | Liên kết users_data.id | 2.000 chủ thẻ |
| `card_brand` | text | Giữ nguyên | Thương hiệu theo nguồn | 4 thương hiệu |
| `card_type` | text | Giữ nguyên | Phân biệt Credit, Debit và Debit (Prepaid) | 2.057, 3.511 và 578 thẻ tương ứng |
| `card_number` | text | Giữ nguyên | Số thẻ, không dùng làm khóa phân tích | Loại khỏi Power BI |
| `expires` | date | text | Đọc Mon-YY, lấy ngày đầu tháng | 07/1997–12/2024 |
| `cvv` | text | Giữ nguyên | Thông tin xác thực nhạy cảm của bộ dữ liệu thực hành | Loại khỏi Power BI |
| `has_chip` | boolean | Giữ nguyên | Thuộc tính vật lý của thẻ | 5.500 có chip, 646 không |
| `num_cards_issued` | smallint | Giữ nguyên | Số thẻ phát hành theo tài khoản | Tổng 9.238, không dùng để đếm mã thẻ |
| `credit_limit` | numeric | text | Bỏ $ sau kiểm mẫu, giữ 0 và cực trị | 0–151.223, tổng đối soát 88.179.698 |
| `acct_open_date` | date | text | Đọc Mon-YY, lấy ngày đầu tháng mở tài khoản | 01/1991–02/2020 |
| `year_pin_last_changed` | smallint | Giữ nguyên | Chỉ có độ chính xác theo năm | 2002–2020 |
| `is_zero_credit_limit` | boolean | Tự tính | credit_limit = 0, áp dụng mọi loại | 31 TRUE |
| `same_open_expiry_month` | boolean | Tự tính | acct_open_date = expires sau quy đổi tháng | 248 TRUE |
| `pin_year_after_expiry` | boolean | Tự tính | Năm đổi PIN lớn hơn năm hết hạn | 268 TRUE |

**Thương hiệu.** Mastercard 3.209, Visa 2.326, Amex 402 và Discover 209. 1.313 khách sở hữu Credit. 432 lượt thử trên ba thẻ Credit hạn mức 0 vẫn được giữ.

## 3. mcc_codes · [SQL đã dùng](../SQL/03_data_cleaning/04_mcc_in_place.sql)

Danh mục gốc không dư khoảng trắng, UPDATE 0 là phù hợp. Mã 3722 và 4112 cùng mô tả Passenger Railways, lần lượt có 214 và 27 lượt. Hiển thị mcc_label, nhóm theo mã để không gộp nhầm. Giữ mô tả chờ xác minh. Mã 4829 có 575.740,00 giá trị dương không ghi lỗi. Loại riêng mã này còn 6.958.147,55, chưa khẳng định tất cả là mua sắm.

| Cột sau xử lý | Kiểu sau | Nguồn hoặc cách tạo | Xử lý và ý nghĩa | Mốc kiểm tra hoặc lưu ý |
|---|---|---|---|---|
| `mcc_id` | text | Giữ nguyên | Khóa chính dạng mã 4 chữ số, giữ số 0 đầu nếu có | 109 mã |
| `description` | text | text | TRIM khi dư khoảng trắng, giữ hai mô tả trùng | 108 tên khác nhau, 0 thiếu |
| `mcc_label` | text | Tự tính | Ghép mã, dấu gạch ngang và mô tả | 109 nhãn riêng |
| `is_money_transfer` | boolean | Tự tính | Mã 4829 được đánh dấu chuyển tiền | 1 mã TRUE |



## 4. transactions_data · [SQL đã dùng](../SQL/03_data_cleaning/06_transactions_in_place.sql)

Không loại lượt lỗi, số âm, số 0 hay giao dịch sau hạn. Dùng trạng thái lỗi và dấu tiền độc lập. Ngày 25/10/2024 vẫn cùng tháng với hạn Oct-24. Chỉ giao dịch từ 11/2024 mới sau hạn trong ví dụ này. Cần tính lại is_after_expiry khi đổi ngày, thẻ, chủ hoặc hạn thẻ.

| Cột sau xử lý | Kiểu sau | Nguồn hoặc cách tạo | Xử lý và ý nghĩa | Mốc kiểm tra hoặc lưu ý |
|---|---|---|---|---|
| `id` | bigint | Giữ nguyên | Khóa chính của một lượt thử giao dịch | 157.224 ID |
| `transaction_datetime` | timestamp without time zone | date (text) | Đọc MDY, giữ ngày giờ và phút theo nguồn, chưa biết múi giờ | 01/01/2022–31/10/2024 |
| `client_id` | integer | Giữ nguyên | Liên kết khách hàng | 303 khách có log |
| `card_id` | integer | Giữ nguyên | Ghép cùng client_id để kiểm đúng chủ | 896 thẻ có log |
| `amount` | numeric(18,2) | Giữ nguyên | Bảo toàn dấu và phần thập phân kể cả lượt lỗi | Tổng có dấu 6.874.483,49 |
| `transaction_method` | text | use_chip (text) | Đổi tên và TRIM | 112.114 Chip, 27.327 Swipe, 17.783 Online |
| `merchant_id` | integer | Giữ nguyên | Mã merchant | 7.562 mã |
| `merchant_city` | text | text | TRIM, chuỗi trống thành NULL, giữ ONLINE | Dùng cùng bang để phân biệt địa danh |
| `merchant_state` | text | text | TRIM, trống thành NULL, chưa tách bang và quốc gia | 17.921 NULL |
| `zip` | text | text | TRIM, trống thành NULL, giữ dạng chữ | 19.106 NULL |
| `mcc` | text | Giữ nguyên | Khóa ngoại sang mcc_codes.mcc_id | 109 mã có log |
| `errors` | text | text | TRIM, trống thành NULL, giữ chuỗi đa lỗi | 154.486 không ghi lỗi, 2.738 có lỗi |
| `is_after_expiry` | boolean | Cập nhật qua JOIN | So tháng giao dịch > tháng hết hạn trên đúng cặp thẻ và chủ | 106.870 TRUE trên 854 thẻ |
| `is_error` | boolean | Tự tính | Có nội dung lỗi sau khi bỏ khoảng trắng | 2.738 TRUE |
| `is_bad_pin` | boolean | Tự tính | Tìm đúng mã Bad PIN trong chuỗi phân cách bằng dấu phẩy | 395 TRUE |
| `is_multiple_errors` | boolean | Tự tính | Chuỗi lỗi có dấu phẩy | 18 TRUE |
| `transaction_type` | text | Tự tính | Dương là Spend, âm là Refund, bằng 0 là Zero | 148.919 Spend, 8.184 Refund, 121 Zero |
| `is_location_inconsistent` | boolean | Tự tính | Thành phố ONLINE nhưng kênh khác Online Transaction | 138 TRUE |



### Đầu ra giao dịch theo hai điều kiện

| Trạng thái | Spend | Refund | Zero | Tổng lượt | Tổng tiền có dấu |
|---|---:|---:|---:|---:|---:|
| Không ghi lỗi | 146.292 | 8.075 | 119 | 154.486 | 6.706.704,55 |
| Có lỗi | 2.627 | 109 | 2 | 2.738 | 167.778,94 |
| Toàn bộ | 148.919 | 8.184 | 121 | 157.224 | 6.874.483,49 |

| KPI | Điều kiện | Giá trị |
|---|---|---:|
| Gross Spending | SUM(amount), is_error = false và transaction_type = 'Spend' | 7.533.887,55 |
| Refund có dấu | SUM(amount), is_error = false và transaction_type = 'Refund' | −827.183,00 |
| Net Spending | SUM(amount), is_error = false | 6.706.704,55 |
| Error Rate | 2.738 ID ghi lỗi / 157.224 lượt | 1,74% |

Tách chuỗi errors theo dấu phẩy khi phân tích tạo 2.756 cặp lượt–mã. Không cộng amount sau tách. Không ghi lỗi chưa xác nhận quyết toán. Chi tiêu chưa phản ánh doanh thu thực nhận.

## 5. Đối soát và sử dụng đầu ra

1. Nối từ transactions_data qua client_id = users_data.id, cặp (card_id, client_id) = cards_data.(id, client_id) và mcc = mcc_codes.mcc_id. Kiểm 157.224 ID và tổng 6.874.483,49 sau ghép. Không cộng lặp hạn mức, thu nhập hay nợ trên từng dòng giao dịch.
2. Khi phân tích độ phủ, bắt đầu từ danh mục rồi LEFT JOIN lịch sử đã gộp. 1.697 khách và 5.250 thẻ không có log trong kỳ chưa thể gọi là rời bỏ hoặc chưa từng sử dụng. Giai đoạn 01/01/2022–31/10/2024 chỉ quan sát 303 khách.
3. Dùng [kiểm tra bốn bảng](../SQL/03_data_cleaning/05_check_four_tables.sql) và [kiểm tra giao dịch](../SQL/03_data_cleaning/07_verify_transactions.sql). Chỉ kiểm tra, không cần chạy lại ALTER. Đối với MCC, dùng SELECT 4–5 của [file MCC](../SQL/03_data_cleaning/04_mcc_in_place.sql). Với Cards, dùng SELECT 5 của [file Cards](../SQL/03_data_cleaning/03_cards_in_place.sql). Câu 8 cũ của file Cards dùng tên cột trước khi đổi nên thay bằng câu E trong kiểm tra bốn bảng.
4. Giữ CSV gốc riêng để tái lập. Không nhập trực tiếp theo cấu trúc cũ vào bảng đã chuyển kiểu. Chỉ chọn cột dùng cho báo cáo, loại số thẻ, CVV, địa chỉ, tọa độ nhà và ID cá nhân khỏi đầu ra chia sẻ.
5. Các chỉ số theo kỳ như Recency, tần suất, mức chi 30 ngày trên hạn mức và trạng thái quay lại thuộc bước phân tích tiếp theo. Chưa lưu cố định vào 53 cột.
