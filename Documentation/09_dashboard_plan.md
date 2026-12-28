# 09 · Aurora Bank | Kế hoạch thiết kế báo cáo Power BI

**Đã chốt V2 cho 4 trang.** [Từ điển KPI và logic chính thức](09_2_kpi_dictionary.md) · [Bản xem trước](../PowerBI/Preview/V2/Aurora_V2.html) · 4 trang · 01/01/2022–31/10/2024 · USD

[Phạm vi và 10 câu chiến lược](../KE_HOACH_AURORA_BANK.md) · [Mục tiêu nghiệp vụ](01_business_understanding.md) · [EDA](06_eda_report.md) · [9 câu Ad Hoc đã thực hiện](07_ad_hoc_report.md) · [Mô hình 5 bảng](08_star_schema_design.md)

## 1. Phạm vi và đường đọc

Kế hoạch gốc yêu cầu Marketing và Rủi ro có trang riêng. Sau EDA, đề xuất thêm Tổng quan và Thẻ & trải nghiệm. Gộp chi tiết ngành hàng, địa bàn vào trang 1 và tách lỗi giao dịch sang trang 3. Báo cáo giữ 4 trang, không tạo lại từng câu Ad Hoc thành một trang hay đưa 9 CSV vào model.

| Trang | Người sử dụng | Quyết định cần hỗ trợ | Câu chiến lược |
|---|---|---|---|
| 01 · Tổng quan tăng trưởng | Ban điều hành, đối tác | Sụt giảm nằm ở tần suất hay giá trị, cần kiểm tra ngành nào? | S2, S4 |
| 02 · Khách hàng & Marketing | Marketing, đội sản phẩm | Nên thử giữ chân nhóm nào, ai có thể cần sản phẩm Credit? | S1, S3, S5 |
| 03 · Thẻ & trải nghiệm giao dịch | Đội thẻ, vận hành | Nên ưu tiên nhóm thẻ nào và xử lý lỗi PIN ở đâu? | S2, S3, S8 |
| 04 · Tín dụng & cảnh báo | Quản trị rủi ro | Phân khúc nào cần rà soát, dữ liệu nào còn thiếu để xét hạn mức? | S6, S7, S9, S10 |

## 2. Quy tắc dùng chung

- Mở báo cáo ở toàn kỳ để đối chiếu SQL. Có nút chọn nhanh 10 tháng đầu 2024 và nút đặt lại. Hiển thị kỳ, phân khúc và ngày cuối nguồn. Giới hạn đến 31/10/2024 dù lịch có đủ năm. So với đúng kỳ năm trước, không so 10 tháng với 12 tháng. Nếu thiếu kỳ gốc hoặc kỳ gốc bằng 0, không hiển thị % tăng trưởng.
- Dòng phạm vi ghi số khách có log / số hồ sơ và thẻ có log / số thẻ trong phân khúc. Hồ sơ và danh mục theo ảnh chụp nguồn, không hồi dựng theo tháng. Phân biệt khách có lượt thử và khách có chi dương không lỗi.
- Đồng bộ slicer kỳ, nhóm thu nhập và nhóm điểm. Dùng drill-down trong biểu đồ theo nhóm thu nhập → nhóm điểm. Muốn mang lựa chọn sang trang khác, chọn bằng slicer đồng bộ hoặc drill-through đã cấu hình. Nhấp một cột riêng lẻ không tự đồng bộ lựa chọn giữa các trang.
- Loại thẻ, kênh, MCC và địa bàn là bộ lọc cục bộ. Khi cần tra lỗi theo MCC từ trang 1, dùng drill-through tới trang 3, truyền MCC, kỳ và phân khúc. Có nút trở về. Chặn tương tác làm sai mẫu số hoặc làm thay đổi mốc đã chốt.
- Kỳ 12 tháng cho VIP và 30 ngày cho Credit kết thúc tại ngày cuối được chọn, tối đa 31/10/2024. Ghi rõ khoảng ngày thực tế. Không cắt cửa sổ bởi ngày đầu của slicer. Nếu nguồn chưa phủ đủ thời gian, báo thiếu kỳ.
- Mặc định chi dương gồm chuyển tiền để khớp SQL. Nút “Gồm / Loại chuyển tiền” tác động các hình chi tiêu trang 1. Nêu lựa chọn khi chuyển trang. Thẻ KPI toàn kỳ dưới đây là mốc kiểm tra, không ghi cứng trên báo cáo.
- Không hiển thị ID thật, số thẻ, CVV, địa chỉ, thu nhập cá nhân, kể cả tooltip và bản xuất. Dùng số liệu nhóm. Trước khi chia sẻ, rà soát quyền xem dữ liệu nền và quy tắc ẩn nhóm quá nhỏ. Thiếu log không đồng nghĩa không sử dụng.

## 3. Bố cục chung

Khung 16:9, đề xuất 1.440 × 810. Tiêu đề và kỳ ở đầu, dưới là một hàng KPI và 2 hàng biểu đồ. Mỗi trang có 5 KPI. Trang 03 và 04 có hai chế độ xem.

```text
Tên trang          Kỳ báo cáo     Thu nhập    Điểm tín dụng    Đặt lại
Phạm vi quan sát    Khách có log / Hồ sơ       Thẻ có log / Danh mục
KPI 1           KPI 2         KPI 3          KPI 4            KPI 5
Biểu đồ chính (60%)                   So sánh bổ trợ (40%)
Vùng chẩn đoán hoặc bảng chi tiết, có nút đổi chế độ nếu cần
Ghi chú phạm vi hoặc hành động                            Điều hướng
```

Nền trắng, chữ xanh đậm #142A43, giá trị chính #086B65, kỳ so sánh #52657A, cảnh báo #A34216 kèm nhãn. Thanh bắt đầu từ 0. Các thay đổi có dấu có đường 0. Nhãn ngang, đơn vị cạnh số, USD rút gọn trên trục và giá trị đầy đủ khi cần. Biểu đồ đường dùng năm-tháng liên tục, không nối tháng thiếu dữ liệu như mức 0. So hai tỷ lệ phải xem cả số lượt và mẫu số.

## 4. Trang 01 · Tổng quan tăng trưởng

**Câu hỏi mở đầu** · Tổng chi gần như đi ngang có che khuất biến động trong mua sắm hay không?

**Năm thẻ V2** · Tổng chi dương | Chi ròng | Khách có chi | Số lượt chi | Giá trị bình quân mỗi lượt chi (ATV). Đặt mức thay đổi so cùng kỳ dưới số chính khi có kỳ hợp lệ. Bộ lọc gồm kỳ, loại thẻ, nhóm thu nhập và nút đặt lại. Chân trang ghi độ phủ, ngày cuối dữ liệu và nhận xét theo kỳ.

| Vùng | Biểu đồ và trường | Cách đọc, tương tác |
|---|---|---|
| Trên trái | Đường theo tháng. Chuyển giữa chi dương, chi ròng và tổng lượt thử. So với cùng kỳ năm trước | Tooltip thêm chi/ngày để kiểm tra ảnh hưởng độ dài tháng. |
| Trên phải | Bảng kỳ chọn, kỳ trước, chênh lệch. Khách có chi, lượt chi/khách, USD/lượt và hoàn tiền | Tích ba thành phần đầu bằng tổng chi dương. Trừ giá trị hoàn tiền để ra chi ròng. |
| Dưới trái · Ngành hàng | Thanh ngang theo mcc_label. Chuyển giữa tổng chi, số lượt chi và tăng trưởng cùng kỳ. Ghi tỷ trọng trên tổng trước Top N | Với tăng trưởng, hiển thị chênh lệch USD quanh 0, kèm % khi có kỳ gốc. |
| Dưới phải · Địa bàn | Chọn Top bang theo chi, Top 5 thành phố theo lượt kèm tiền hoặc ma trận 10 bang × 10 MCC theo USD. Cho phép phóng to ma trận | Chọn hai Top 10 độc lập trong cùng kỳ và mẫu. Tách Online, DC, quốc gia và thiếu bang khỏi so sánh 50 bang. Ghi phần chi bị loại. Đây là địa điểm merchant. |

**Đối chiếu** · Tháng 1–10/2024 so với 1–10/2023, số lượt chi giảm 252, bình quân tăng từ 51,37 lên 51,66 USD. Tổng chi giảm 573,62 USD, bỏ chuyển tiền giảm 4.293,62 USD. Hiển thị cả USD vì tỷ lệ ban đầu chỉ khoảng −0,026%. Toàn kỳ, 5541 đứng đầu theo giá trị và 5411 dẫn số lượt trong Top 10. Đếm mọi lượt năm 2023 được 55.507.

## 5. Trang 02 · Khách hàng & Marketing

**Câu hỏi** · Nhóm nào chi đều, nhóm nào có hồ sơ tín dụng tốt nhưng ít sử dụng Credit?

**Năm thẻ** · Hồ sơ trong phân khúc | Khách có chi | Chi bình quân/khách có chi | Thu nhập năm bình quân | Ứng viên VIP quan sát được. Nhãn VIP ghi cửa sổ riêng.

| Vùng | Biểu đồ và trường | Cách đọc, tương tác |
|---|---|---|
| Trái | Thanh ngang. Y = nhóm thu nhập → nhóm điểm. X = chi bình quân/khách có chi. Tooltip có tổng chi, quy mô hồ sơ, khách có log, khách có chi | Chọn nhóm để lọc cơ cấu MCC. Có thể đổi trục phân loại sang nhóm tuổi nguồn hoặc giới tính. Không tính ngược tuổi. |
| Phải | Thanh ngang Top 5 MCC theo tỷ trọng chi của nhóm, kèm % so với toàn mẫu cùng kỳ | Phát hiện sở thích có thể thử ưu đãi. Chỉ có kết luận “ưa thích” sau khi kiểm tra tính lặp theo tháng. |
| Dưới trái | Bảng chọn VIP theo điều kiện lồng nhau. Hồ sơ thuộc Top 10% thu nhập → có log trong cửa sổ → chi ít nhất 9/12 tháng | Ghi riêng số chưa quan sát được. Không gọi phần giảm giữa hai hàng là tỷ lệ mất khách. |
| Dưới phải | Mặc định cột chồng tuổi theo giới tính. Chuyển sang ma trận theo 5 nhóm điểm. Số chủ Credit, số chủ đủ lịch sử, lượt Credit/khách/tháng, số ít dùng | Đề xuất điểm ≥740, tần suất thuộc 25% thấp nhất trong nhóm đủ lịch sử. Kiểm tra độ nhạy ở 670 và trường hợp đồng hạng. Chưa đề xuất tăng hạn mức. |

**Quy ước cần duyệt** · Chia 5 nhóm thu nhập theo ngũ phân vị hồ sơ gốc, chốt ranh giới trước khi áp slicer. Top 10% là tiêu chí riêng, xếp trên toàn bộ hồ sơ thu nhập hợp lệ. Giữ đồng hạng ở ngưỡng. Tuổi dùng current_age. Nếu so thế hệ, dùng birth_year. Khi chưa chứng minh đủ lịch sử thẻ, ghi “ít dùng trong mẫu quan sát” và tách nhóm không có căn cứ đánh giá.

**Kiểm tra khả thi từ CSV** · Tại 31/10/2024, 200 hồ sơ thuộc Top 10% thu nhập, 23 có log, 23 chi đủ 12 tháng từ 11/2023 đến 10/2024. Tiêu chí 9/12 chưa phân biệt thêm trong 23 người này. Cần xét mức biến động hoặc suy giảm tần suất trước khi ưu tiên. Có 236 hồ sơ sinh từ 1997, không có log. Hiện “chưa quan sát được chi tiêu” thay cho 0 USD/khách. Sáu người thuộc cả hai Top 10 chi tháng cuối và 24 tháng là kết quả A02/A07, không mặc định nằm trong nhóm VIP.

**Hai thử nghiệm giữ chân** · (1) Chăm sóc chủ động khi khách từng chi đều giảm tần suất so với chính họ, theo dõi tỷ lệ còn chi sau 90 ngày. (2) Ưu đãi theo MCC sử dụng lặp, đo phần chi ròng tăng thêm và chi phí trên mỗi khách giữ được so với nhóm đối chứng. Chưa có kết quả sau can thiệp.

## 6. Trang 03 · Thẻ & trải nghiệm giao dịch

**Câu hỏi** · Thẻ nào được dùng, lỗi tập trung ở đâu và nên ưu tiên xử lý PIN tại đâu?

**Năm thẻ** · Tổng số thẻ | Độ phủ thẻ trong danh mục | Tổng lượt thử | Tỷ lệ lỗi kèm số lượt | Lượt Bad PIN kèm số khách ảnh hưởng. Tooltip có tỷ lệ không ghi lỗi và tỷ lệ PIN trên 1.000 lượt cùng phạm vi.

| Vùng | Biểu đồ và trường | Cách đọc, tương tác |
|---|---|---|
| Trái | Thanh ngang nhóm theo loại thẻ hoặc thương hiệu. So thẻ có log và chưa có log bằng thanh chồng số lượng. Chuyển chỉ tiêu sang lượt chi/thẻ có chi hoặc USD/thẻ có chi | Phân biệt số thẻ sở hữu và sử dụng. Khi so thương hiệu, thêm tỷ trọng trên danh mục. Kênh và MCC không tác động đến biểu đồ độ phủ. |
| Phải | Đường theo tháng. Y = Bad PIN trên 1.000 lượt của kênh đang xem. Tooltip có lượt lỗi, tổng lượt và khách ảnh hưởng | Xem lỗi tăng kéo dài hay chỉ xuất hiện một tháng. Chưa biết chính xác lượt yêu cầu PIN. |
| Dưới · Điểm phát sinh | Ma trận. Hàng = phương thức → loại thẻ → MCC. Cột = lượt thử, lượt lỗi, % lỗi, số Bad PIN, PIN/1.000 lượt và khách bị ảnh hưởng | So số lượng và tỷ lệ cạnh nhau. Xem merchant trong phạm vi nội bộ bằng nhóm tổng hợp nếu đủ mẫu. Không tô nhóm có mẫu nhỏ như kết luận chắc chắn. |
| Dưới · Mã lỗi | Thanh ngang theo 7 mã lỗi. X = lượt có mã. Kèm tỷ lệ trên tổng lượt và số khách bị ảnh hưởng | Chỉ triển khai sau khi tách đúng mã. Khi chọn mã lỗi, tổng lượt thử dùng làm mẫu số vẫn giữ nguyên trong cùng kỳ, kênh và phân khúc. |

**Chế độ hiệu quả thẻ** · So sánh chi trên thẻ, lượt trên thẻ, cơ cấu thương hiệu và phương thức giao dịch. Chế độ trải nghiệm hiển thị đồng thời 4 vùng ở trên.

**Đối chiếu** · 2.738 lượt lỗi, 2.756 lần xuất hiện mã. 395 lượt Bad PIN ảnh hưởng 198 khách. Chip Debit chiếm 264/395 lượt, khoảng 3,67 trên 1.000 lượt. Swipe Prepaid có 10/1.586 lượt, khoảng 6,31 trên 1.000. Không xếp ưu tiên theo tỷ lệ đơn lẻ. Trong 5.250 thẻ thiếu log toàn kỳ, 244 thuộc khách có log trên thẻ khác. Không suy ra đủ điều kiện đóng thẻ.

**Ba thử nghiệm PIN** · (1) Hướng dẫn hỗ trợ PIN trên kênh chính thức sau lỗi đầu, đo tái lỗi trong 24 giờ. (2) Kiểm tra hướng dẫn tại merchant có lỗi kéo dài sau khi so cùng kênh và loại thẻ, đo lỗi/1.000 lượt so với nhóm tương đồng. (3) Hỗ trợ đặt lại PIN qua kênh xác thực cho khách tái lỗi nhiều ngày, theo dõi tái lỗi 30 ngày và tỷ lệ có lượt không ghi lỗi sau hỗ trợ. Đưa vào vùng “Hành động” có thể mở, không ghi là hiệu quả đã đạt.

## 7. Trang 04 · Tín dụng & cảnh báo

**Câu hỏi** · Tín hiệu nào đáng rà soát và tín hiệu nào đang bị giới hạn bởi dữ liệu?

**Năm thẻ** · Trung vị điểm tín dụng | Trung vị nợ/thu nhập năm | Hồ sơ cần rà soát (136) | Số cặp khách–ngày ≥3 bang | Số lượt vượt P95 ngành. Hai thẻ đầu là hồ sơ, hai thẻ sau là hoạt động. Gắn nhãn kỳ tương ứng.

| Vùng | Biểu đồ và trường | Cách đọc, tương tác |
|---|---|---|
| Trái | Cột từ 0. X = Poor → Fair → Good → Very Good → Excellent. Y = số hồ sơ, nhãn % danh mục | So quy mô từng nhóm, tooltip có số khách có log. |
| Phải | Financial Risk Matrix 5 nhóm điểm × 4 tứ phân vị nợ/thu nhập năm. Ghi số khách và % theo hàng. | Nhấn màu Poor và Fair thuộc Q4. Giữ ma trận ở cả hai chế độ. |
| Dưới · Chế độ tín dụng | Scatter thu nhập và tổng nợ, bảng chi Credit 30 ngày / hạn mức theo nhóm điểm | 181 khách có chi, 179 người đủ điều kiện tính trung vị. Hai vùng tiếp theo dùng cho chế độ cảnh báo. |
| Dưới trái | Cột theo tháng. Y = số cặp khách–ngày có lượt tại ≥3 bang Mỹ | Mỗi cặp tính một lần. Dùng ngày và mã bang hợp lệ như A06. Toàn kỳ 32 cặp thuộc 31 khách. Chưa biết cùng một thẻ hoặc khách thực sự có mặt tại địa điểm. |
| Dưới phải | Thanh ngang theo MCC. X = tổng USD của lượt chi vượt P95. Tooltip có số lượt, cỡ mẫu, P95 và tỷ trọng giá trị vượt ngưỡng | Ngưỡng cố định theo toàn bộ mẫu chi hợp lệ từng MCC như A09. Toàn kỳ 7.314 lượt, 1.132.519,76 USD. Chỉ dùng phân tích lịch sử. |

**Giới hạn cần hiển thị** · Không áp ngưỡng DTI tháng 40% cho tổng nợ/thu nhập năm. A05 có 12 khách hạn mức bằng 0, 1.277/1.313 chủ Credit có thẻ đã qua tháng hết hạn ghi nhận. Tỷ lệ chi 30 ngày/hạn mức chưa cho biết dư nợ hay quá hạn. S10 cần lịch sử thu nhập, tất toán, thanh toán và hạn mức hiệu lực. Không gán nhãn vỡ nợ, gian lận, tăng hạn mức hay cộng hai chỉ số cảnh báo khác đơn vị.

## 8. Kế hoạch triển khai và nghiệm thu

| Bước | Việc thực hiện | Điều kiện qua bước |
|---|---|---|
| 09.1 | Rà quan hệ 1→n một chiều, lịch và 9 measure trong [08_check_model.dax](../PowerBI/08_check_model.dax). So [SQL 03](../SQL/06_data_modeling/03_check_filters.sql) | Toàn kỳ 2.000/303 khách, 6.146/896 thẻ, 157.224 lượt. Nhóm Good có 931 hồ sơ, 2.984 thẻ, 158 khách có log, 83.493 lượt. |
| 09.2 | Chốt tên, tử số, mẫu số, kỳ và bộ lọc. Tạo nhóm thu nhập, thứ tự điểm, nhóm tuổi và chỉ báo Top 10% trong DimCustomer. | Mỗi nhóm có số hồ sơ và độ phủ. Nhóm chưa quan sát được trả trống cho chỉ tiêu hành vi. |
| 09.3 | Làm mẫu trang 1, sau đó trang 2, 3, 4. Dựng các chức năng chi tiết sau khi số tổng đúng. | Tháng 10/2024 đạt 230.124,77 USD chi dương. Toàn kỳ đạt 7.533.887,55 USD, bỏ chuyển tiền còn 6.958.147,55 USD, chi ròng 6.706.704,55 USD. |
| 09.4 | Hoàn thiện ba phần cần logic bổ sung bên dưới. Đồng bộ slicer, thiết lập drill-through, Reset, kiểm tra tỷ lệ, màu và nhãn. | So với A01, A06, A09 ở toàn kỳ và một tháng. Xóa lọc phải khôi phục tổng. Thử năm 2022 thiếu kỳ so sánh và nhóm Gen Z không có log. |
| 09.5 | Kiểm tra trên màn hình thật và bản xuất. Rà quyền dữ liệu nền và tooltip. | Đọc được tên MCC dài, phân biệt tỷ lệ với số lượng khi bỏ màu, không lộ thông tin cá nhân. |

### Quy ước tính và phần cần bổ sung

- Lượt chi = số dòng amount > 0 và is_error = false. Tổng chi = tổng amount cùng điều kiện. Chi ròng = tổng amount có dấu của lượt không ghi lỗi. Khách có chi và thẻ có chi là số mã khác nhau cùng điều kiện. Tần suất = lượt chi / khách có chi. Giá trị mỗi lượt = tổng chi / lượt chi. Dùng tỷ lệ từ tổng, không lấy trung bình tỷ lệ của nhóm.
- Tỷ lệ lỗi = lượt có is_error / tổng lượt thử. Tỷ lệ không ghi lỗi = 1 − tỷ lệ lỗi nếu có lượt. Khi mẫu số bằng 0, để trống và ghi lý do. Bộ lọc nhóm khách cần truyền sang DimCard khi tính số thẻ hoặc hạn mức, theo TREATAS đã chuẩn bị.
- **S8** · Dùng is_bad_pin ngay. Để đủ 7 mã, thêm truy vấn phụ các cặp transaction_id–mã lỗi duy nhất có quan hệ nhận lọc từ fact, hoặc 7 phép đếm khớp đúng mã. Không nhân bản FactTransaction. Dùng số ID duy nhất trên fact cho tổng lỗi.
- **S7 nhiều bang** · Đếm nhóm client_id và transaction_date có ít nhất 3 mã bang Mỹ hợp lệ, gồm mọi lượt như A06. Giữ phạm vi ngày và phân khúc. Không để slicer bang hoặc MCC thu hẹp tập bang trong ngày.
- **S7 P95** · Tính ngưỡng từ chi dương không lỗi theo MCC trong SQL rồi gắn cờ ở cấp transaction_id hoặc dùng measure tương đương. Kiểm lại số dòng và tiền nếu sửa view. Không tự thay đổi ngưỡng khi lọc nhóm khách. Khi chuyển sang cảnh báo thực tế phải dùng lịch sử có sẵn trước giao dịch.

Đây là đặc tả thiết kế. Chưa dựng visual, thay đổi PBIX hay xác nhận các tương tác trên báo cáo thực tế.
