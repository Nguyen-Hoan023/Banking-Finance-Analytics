# 08 · Aurora Bank — Thiết kế mô hình Power BI

**Phương án triển khai.** Dùng [5 view PostgreSQL](08_implementation.md) từ 4 bảng đã chuẩn hóa, bao gồm lịch tạo bằng SQL. Nạp vào Power BI ở chế độ Import. Không cần thêm schema PostgreSQL để thiết kế mô hình này.

## 1. Sơ đồ và quan hệ

```text
                          DimDate
                             1
                             ↓ *
DimCustomer  1 ──→ *  FactTransaction  * ←── 1  DimCard
                             * ↑
                               1
                            DimMCC
```

| Phía 1 (khóa duy nhất) | Phía nhiều (khóa lặp) | Tác dụng của bộ lọc |
|---|---|---|
| DimCustomer[client_id] | FactTransaction[client_id] | Xem lượt và số tiền theo hồ sơ khách |
| DimCard[card_id] | FactTransaction[card_id] | Phân tích theo loại thẻ, thương hiệu và chip |
| DimMCC[mcc_id] | FactTransaction[mcc] | Chọn ngành hàng hoặc loại chuyển tiền |
| DimDate[date] | FactTransaction[transaction_date] | Xem theo ngày, tháng, quý, năm |

Cả 4 quan hệ đều hoạt động, lọc một chiều từ phía 1 đến phía nhiều. Các khóa hai bên phải cùng kiểu dữ liệu. Ẩn khóa và mã kỹ thuật khỏi danh sách trường cho người dùng báo cáo. Đặt mặc định không tự cộng cho ID, điểm tín dụng, tuổi, năm và tỷ lệ.

## 2. Từ điển cột đề xuất

Tên trong ngoặc chỉ tên gốc nếu đổi tên. Các cột khác giữ tên PostgreSQL trừ khi ghi là tạo mới.

### DimCustomer · 2.000 khách từ users_data

Một dòng là một khách, kể cả 1.697 khách chưa có log. Hồ sơ là thông tin tại lần trích xuất. Không có lịch sử theo tháng của thu nhập hoặc điểm tín dụng.

| Cột | Dùng để làm gì |
|---|---|
| client_id (id) | Khóa khách duy nhất, số nguyên. Giữ cả ID 0. |
| current_age | Tuổi nguồn để mô tả nhóm tuổi. Không tính ngược tuổi tại giao dịch. |
| birth_year | Xác định thế hệ theo năm sinh nếu so sánh Gen Z với nhóm khác. |
| gender | Phân tích cơ cấu giới tính của phân khúc. |
| yearly_income | Thu nhập năm, dùng xếp nhóm thu nhập và chọn Top 10% trên tập hồ sơ hợp lệ. |
| total_debt | Tổng nợ theo hồ sơ. Cộng mỗi khách một lần. |
| debt_to_annual_income | Tổng nợ chia thu nhập năm, hiển thị dạng %. Không cộng tỷ lệ, không áp ngưỡng DTI trả nợ tháng. |
| credit_score | Điểm gốc, dùng so sánh và tính trung bình. |
| credit_score_bucket | Năm nhóm Poor, Fair, Good, Very Good, Excellent đã chuẩn hóa. |

Số thẻ thực tế lấy từ DimCard. Không cần nạp lại num_credit_cards. Để địa chỉ, tọa độ cá nhân, tháng sinh, tuổi nghỉ hưu và thu nhập bình quân đầu người ngoài mô hình ban đầu.

### DimCard · 6.146 thẻ từ cards_data

Một dòng là một mã thẻ, kể cả 5.250 thẻ chưa có log. Giữ hạn mức tại đúng cấp thẻ vì một thẻ có nhiều giao dịch.

| Cột | Dùng để làm gì |
|---|---|
| card_id (id) | Khóa thẻ duy nhất. |
| client_id | Mã chủ thẻ, ẩn trong báo cáo. Dùng khi cần lọc danh mục thẻ theo tập khách. |
| card_type | Credit, Debit hoặc Debit (Prepaid). Chỉ lọc Credit khi tính hạn mức tín dụng. |
| card_brand | So sánh thương hiệu và số thẻ thuộc từng hãng. |
| has_chip | Thẻ có chip hay không. Kênh thực tế nằm ở fact. |
| credit_limit | Hạn mức ghi nhận, tính một lần cho mỗi thẻ. |
| acct_open_date | Tháng mở, dùng rà soát thẻ mở lâu nhưng thiếu log. |
| expires | Tháng hết hạn ghi nhận, dùng kiểm tra độ tin cậy của hạn mức. |
| year_pin_last_changed | Năm đổi PIN gần nhất, dùng khi phân tích lỗi PIN. |

Không nạp card_number hoặc cvv. Không cần cột trạng thái Active cố định vì định nghĩa hoạt động phụ thuộc kỳ được chọn. Không lấy ngày hết hạn làm bằng chứng thẻ đã bị đóng.

### DimMCC · 109 mã từ mcc_codes

| Cột | Dùng để làm gì |
|---|---|
| mcc_id | Khóa dạng văn bản, giữ đủ bốn chữ số. |
| mcc_label | Mã kèm tên ngành để hiển thị đủ 109 ngành dù chỉ có 108 mô tả khác nhau. |
| is_money_transfer | Bật hoặc loại chuyển tiền MCC 4829 khi so sánh chi tiêu. |

Nhãn đã bao gồm mô tả. MCC là loại hình kinh doanh, merchant_id là mã đơn vị chấp nhận thanh toán.

### DimDate · 1.096 ngày từ 01/01/2022 đến 31/12/2024

View public.dim_date dùng GENERATE_SERIES từ đầu năm đầu tiên đến cuối năm cuối có log. Dùng lịch đủ năm, liên tục và đánh dấu bảng ngày theo date. Giới hạn báo cáo đến 31/10/2024. Không hiển thị hai tháng cuối năm như tháng có chi tiêu bằng 0.

| Cột | Dùng để làm gì |
|---|---|
| date | Khóa ngày duy nhất, không có giờ. |
| year | So sánh năm và chọn kỳ báo cáo. |
| quarter | Drill-down từ năm xuống quý. |
| month_number | Số tháng 1–12 để sắp tên tháng hoặc so cùng kỳ. |
| month_name | Tên tháng, sắp theo month_number. |
| year_month | Nhãn YYYY-MM cho chuỗi thời gian, tránh gộp cùng tháng của nhiều năm. |

### FactTransaction · 157.224 lượt từ transactions_data

Một dòng là **một lượt thử giao dịch**. Giữ cả lượt lỗi, số tiền âm, bằng 0 và sau tháng hết hạn. Không tách một giao dịch thành nhiều dòng theo mã lỗi trong fact.

| Cột | Dùng để làm gì |
|---|---|
| transaction_id (id) | Mã lượt thử duy nhất, để kiểm tra trùng và truy vết. |
| transaction_datetime | Thời điểm chính xác để tính khoảng nghỉ, thứ tự các lượt và thời gian thử lại. |
| transaction_date (tạo mới) | Phần ngày của transaction_datetime, dùng nối DimDate. |
| client_id | Khóa khách, đếm khách có log trong phạm vi đang chọn. |
| card_id | Khóa thẻ, đếm thẻ có log trong phạm vi đang chọn. |
| mcc | Mã ngành dạng văn bản, nối DimMCC. |
| amount | Tiền USD có dấu, dùng kiểu số thập phân cố định. |
| transaction_type | Spend, Refund, Zero theo dấu tiền. Cần xét thêm cờ lỗi. |
| transaction_method | Chip, Swipe hoặc Online theo lượt. |
| merchant_id | Phân tích nơi phát sinh lỗi lặp lại. Không dùng như mã địa điểm duy nhất. |
| merchant_city | Thành phố merchant hoặc ONLINE. Dùng cùng bang để tránh gộp thành phố trùng tên. |
| merchant_state | Bang hoặc tên quốc gia theo nguồn. Chỉ dùng mã bang hợp lệ cho phân tích nhiều bang. |
| errors | Nội dung lỗi gốc để kiểm tra chi tiết, có thể gồm nhiều mã. |
| is_error | Phân biệt lượt ghi lỗi với lượt không ghi lỗi. |
| is_bad_pin | Nhận diện Bad PIN kể cả khi đi kèm mã khác. |
| is_after_expiry | Cảnh báo lượt sau tháng hết hạn ghi nhận, chưa xác nhận gian lận. |
| is_location_inconsistent | Đánh dấu bất nhất ONLINE và kênh giao dịch, hỗ trợ rà soát địa lý. |

## 3. Ba quy tắc tránh sai kết quả

1. **Đếm đúng đối tượng.** Tổng hồ sơ từ DimCustomer, tổng thẻ từ DimCard. Đếm mã khách hoặc thẻ khác nhau ở fact để biết đối tượng có log. Muốn đo khách có chi, lọc thêm amount > 0 và is_error = false. Lọc tháng chỉ tác động lên fact, không tái tạo danh mục thẻ của tháng đó.
2. **Tách danh mục và hành vi.** Không nối trực tiếp DimCustomer với DimCard trong sơ đồ này. Khi chọn nhóm điểm và cần tính toàn bộ thẻ hoặc hạn mức của nhóm, dùng measure áp tập DimCustomer[client_id] lên DimCard[client_id] bằng TREATAS. Khi chọn loại thẻ và muốn đếm chủ sở hữu, đếm mã chủ khác nhau ở DimCard. Muốn biết người thực sự có log của loại thẻ ấy, đếm ở fact. Không dùng fact để suy ra danh mục thẻ chưa có log.
3. **Giữ đúng cấp của cảnh báo.** A06 đếm khách–ngày, A09 đếm lượt. Giữ 9 kết quả SQL làm đối chiếu. Nếu dashboard cần lọc theo từng mã lỗi, mới bổ sung bảng cặp transaction_id và error_code. Nếu cần cờ A09, có thể ghép theo transaction_id sau khi kiểm tra khóa duy nhất và xác định kỳ tính P95. Không cộng tiền trên dữ liệu đã tách lỗi.

## 4. Kiểm tra chấp nhận trước khi vẽ biểu đồ

| Kiểm tra khi bỏ bộ lọc | Kết quả dự kiến |
|---|---:|
| Hồ sơ / khách có log | 2.000 / 303 |
| Thẻ / thẻ có log | 6.146 / 896 |
| Tổng lượt / lỗi / Bad PIN | 157.224 / 2.738 / 395 |
| Chi dương không ghi lỗi gồm chuyển tiền | 7.533.887,55 USD |
| Chi dương không ghi lỗi bỏ MCC 4829 | 6.958.147,55 USD |
| Chi ròng không ghi lỗi | 6.706.704,55 USD |
| Chọn tháng 10/2024, chi dương không ghi lỗi | 230.124,77 USD |

Kiểm tra thêm một nhóm điểm với SQL độc lập để bảo đảm tổng số thẻ và hạn mức thay đổi theo nhóm, kể cả thẻ chưa giao dịch. Không dùng số tiền chi làm doanh thu ngân hàng. Không suy ra nợ quá hạn, GPS giao dịch hoặc tài sản ròng từ các trường hiện có.

[Từ điển nguồn](05_data_dictionary.csv) · [EDA](06_eda_report.md) · [Ad Hoc](07_ad_hoc_report.md)
