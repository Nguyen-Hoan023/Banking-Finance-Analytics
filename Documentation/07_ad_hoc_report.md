# Aurora Bank | 07 · Báo cáo Ad Hoc Analysis

**Phạm vi** · 01/01/2022–31/10/2024 · USD · PostgreSQL · 9 yêu cầu nghiệp vụ

## Tóm tắt cho người ra quyết định

- **Marketing** có thể ưu tiên tìm hiểu 6 khách vừa thuộc Top 10 tháng 10/2024 vừa thuộc Top 10 trong 24 tháng. Bốn khách còn lại cần kiểm tra tính lặp lại của mức chi cao.
- **Đội Thẻ** nên xác minh độ phủ lịch sử trước khi đóng thẻ. Trong 5.250 thẻ thiếu log, 5.006 thuộc khách hoàn toàn không xuất hiện trong dữ liệu giao dịch.
- **Đội giữ chân** có 14 trường hợp từng gián đoạn trên 30 ngày. Cả 14 đều có lượt trong tháng cuối. Muốn cảnh báo hiện tại cần tính thêm thời gian từ lần cuối tới ngày chốt.
- **Vận hành và Rủi ro** cần tách lỗi kỹ thuật khỏi các lý do từ chối khác. Hai bộ lọc địa lý và số tiền tạo danh sách để rà soát, chưa có nhãn xác nhận gian lận.

## A01 · Q5 | Chất lượng hệ thống giao dịch

**Mục đích.** Báo cáo cho ban lãnh đạo chất lượng xử lý giao dịch và quy mô từng nhóm lỗi để phân công kiểm tra.

Trong 157.224 lượt thử, 2.738 lượt ghi lỗi (1,74%). Có 2.756 lần xuất hiện mã lỗi do 18 lượt mang hai mã. Mẫu số của tỷ lệ lỗi là số lượt thử, mỗi lượt lỗi chỉ tính một lần.

| Mã lỗi | Số lần xuất hiện |
|---|---:|
| Insufficient Balance | 1.773 |
| Bad PIN | 395 |
| Technical Glitch | 329 |
| Bad Card Number | 97 |
| Bad Expiration | 74 |
| Bad CVV | 71 |
| Bad Zipcode | 17 |

Thiếu số dư đứng đầu. Mã Technical Glitch xuất hiện 329 lần, tương đương khoảng 0,21% tổng lượt. Dùng nhóm này làm điểm xuất phát khi kiểm tra kỹ thuật. Tỷ lệ lỗi chung 1,74% bao gồm cả thiếu số dư và nhập sai thông tin, nên không thể dùng để suy ra thời gian hệ thống ngừng hoạt động.

## A02 · Q6 | Phân khúc khách hàng tiềm năng

**Mục đích.** Cung cấp cho Marketing nhóm khách chi cao trong tháng để phân khúc theo hồ sơ và mức độ duy trì chi tiêu.

Tháng 10/2024, Top 10 chi **29.819,39 USD** qua 305 lượt, chiếm 12,96% tổng chi tháng (230.124,77 USD). Mức chi từng người từ 2.291,68 đến 3.965,25 USD. Nhóm gồm 5 nữ và 5 nam, thu nhập năm trung vị 67.595,50 USD.

Đối chiếu A07 cho thấy 6 người cũng nằm trong Top 10 theo tổng chi 24 tháng. Ưu tiên xem xét nhóm này cho chiến dịch duy trì quan hệ. Với 4 người còn lại, kiểm tra thêm các tháng liền trước để nhận biết mức chi tăng gần đây hoặc khoản chi đơn lẻ. Mẫu 10 người chưa đủ để kết luận về giới tính hay tài sản ròng.

## A03 · Q7 | Khách hàng thường chi vào đâu?

**Mục đích.** Xác định ngành hàng nhận nhiều tiền nhất và phân biệt với nhóm có tần suất giao dịch cao.

| Hạng theo giá trị | MCC | Danh mục | Lượt chi | USD |
|---:|---|---|---:|---:|
| 1 | 5541 | Trạm xăng | 13.209 | 632.671,41 |
| 2 | 4829 | Chuyển tiền | 6.912 | 575.740,00 |
| 3 | 5411 | Cửa hàng thực phẩm và siêu thị | 18.140 | 490.558,89 |
| 4 | 5499 | Cửa hàng thực phẩm khác | 14.126 | 467.511,21 |
| 5 | 5300 | Câu lạc bộ bán sỉ | 7.396 | 456.922,65 |
| 6 | 5912 | Nhà thuốc | 8.855 | 418.424,35 |
| 7 | 4900 | Điện, nước và tiện ích | 3.007 | 349.865,29 |
| 8 | 5311 | Cửa hàng bách hóa | 5.798 | 327.471,57 |
| 9 | 5812 | Nhà hàng và quán ăn | 11.560 | 310.979,57 |
| 10 | 4814 | Viễn thông | 2.746 | 306.548,33 |

Top 10 chiếm 57,56% tổng chi dương, tương đương 4.336.693,27 USD. Trạm xăng dẫn đầu theo giá trị. Siêu thị có nhiều lượt nhất trong bảng. Tách 4829 khi diễn giải nhu cầu mua sắm vì chuyển tiền chiếm vị trí thứ hai.

## A04 · Q9 | Rà soát thẻ lâu năm để giảm chi phí quản lý

**Mục đích.** Lập danh sách thẻ mở trên hai năm cần xác minh trước khi chủ động đóng thẻ không còn sử dụng và giảm chi phí duy trì.

Có **5.250 thẻ** thuộc 1.869 khách không ghi nhận lượt thử nào trên thẻ trong kỳ. Gồm 2.987 Debit, 1.760 Credit và 503 Debit trả trước. Cả danh mục đã mở trước mốc hai năm.

| Đối chiếu A04 với khách có log ở A07 | Khách | Thẻ thiếu log |
|---|---:|---:|
| Khách vẫn có log ở thẻ khác | 172 | 244 |
| Khách không có log trên bất kỳ thẻ nào | 1.697 | 5.006 |

Ưu tiên kiểm tra 244 thẻ ở nhóm đầu để tìm thẻ đã thay thế hoặc ngừng sử dụng riêng lẻ. Có 5.047/5.250 thẻ đã qua tháng hết hạn ghi nhận trước 10/2024. Đối chiếu trạng thái mở, gia hạn, thay thẻ, lịch sử đầy đủ và chi phí thực tế trước khi đề xuất đóng. Chưa thể ước tính khoản tiết kiệm hoặc kết luận chưa từng dùng từ khi phát hành.

## A05 · Q8 | Sàng lọc áp lực sử dụng hạn mức Credit

**Mục đích.** Tìm khách có mức chi lớn so với hạn mức để ưu tiên kiểm tra giả thuyết về rủi ro mất khả năng trả nợ.

Từ 02/10 đến 31/10/2024, 181 trong 1.313 khách sở hữu Credit có chi dương quan sát được. Có 1.301 tỷ lệ tính được và 12 trường hợp tổng hạn mức bằng 0. Ba tỷ lệ cao nhất là **33,57%, 24,77% và 19,97%**. Cả ba hồ sơ đều chỉ có một thẻ Credit và tháng hết hạn ghi nhận đã qua trước tháng 10.

Tỷ lệ = tổng chi Credit dương không ghi lỗi trong 30 ngày / tổng hạn mức Credit ghi nhận của khách. Có 1.277 khách có ít nhất một thẻ qua tháng hết hạn. Cần xác minh hạn mức còn hiệu lực trước khi xếp ưu tiên. Thiếu số dư nợ, lịch trả nợ và nhãn vỡ nợ nên chưa đo được mức sử dụng tín dụng theo dư nợ hoặc chứng minh tỷ lệ cao đi kèm xác suất vỡ nợ cao.

## A06 · Q10 | Cảnh báo thẻ bị sao chép hoặc đánh cắp

**Mục đích.** Tìm trường hợp giao dịch tại nhiều bang trong ngày để hỗ trợ rà soát nghi vấn sao chép thẻ hoặc sử dụng trái phép.

Có **32 cặp khách–ngày thuộc 31 khách**, mỗi cặp ghi nhận đúng 3 bang, tổng cộng 102 lượt với tổng tiền có dấu 7.708,06 USD. Một khách xuất hiện ở hai ngày. Chỉ tính lượt có mã bang Mỹ hợp lệ, loại DC. Tổng tiền gồm cả lượt lỗi và tiền âm nên chưa thể coi là thiệt hại.

Quy tắc hiện gộp mọi thẻ của khách, kể cả giao dịch online. Trước khi chuyển điều tra, đối chiếu cùng mã thẻ, thời gian giữa các lượt và kênh giao dịch trực tiếp. Bang của merchant có thể khác nơi khách thực sự giao dịch.

## A07 · Q11 | Đóng góp của khách hàng và dữ liệu nền cho LTV

**Mục đích.** Xác định khách đóng góp nhiều nhất về tiền và số lượt, đồng thời chuẩn bị chuỗi khách–tháng cho mô hình giá trị vòng đời khách hàng (LTV).

Từ 11/2022 đến 10/2024, 303 khách có 7.272 dòng khách–tháng. Tổng chi 24 tháng là **5.313.474,42 USD**. Top 10 đóng góp 574.417,01 USD (10,81%).

| Hạng | Mã khách nội bộ | Chi 24 tháng (USD) |
|---:|---:|---:|
| 1 | 96 | 95.863,17 |
| 2 | 464 | 60.081,50 |
| 3 | 285 | 58.734,79 |
| 4 | 208 | 57.852,74 |
| 5 | 488 | 54.781,51 |
| 6 | 490 | 54.156,36 |
| 7 | 52 | 50.285,12 |
| 8 | 303 | 49.962,42 |
| 9 | 114 | 48.157,61 |
| 10 | 165 | 44.541,79 |

Khách 96 chi đủ 24 tháng. Khách 114 dẫn đầu về tần suất với 1.346 lượt thử, trong đó 1.106 lượt chi dương không lỗi theo đối chiếu CSV gốc. Hai tiêu chí xếp hạng dẫn tới hai khách khác nhau.

Dùng tổng monthly_spending cho cửa sổ 24 tháng. Tổng cumulative_spending riêng tại tháng cuối là 7.533.887,55 USD vì gồm 10 tháng đầu năm 2022. Khi xây LTV cần bổ sung doanh thu, chi phí và thời gian duy trì quan hệ. Chỉ dùng lịch sử có sẵn tại từng thời điểm dự báo.

## A08 · Q12 | Dấu hiệu gián đoạn và cảnh báo rời bỏ

**Mục đích.** Dùng khoảng cách giữa hai lượt liên tiếp để phát hiện gián đoạn bất thường và chuẩn bị quy tắc cảnh báo sớm.

**14/303 khách (4,62%)** từng có khoảng nghỉ trên 30 ngày. Khoảng dài nhất 61,77 ngày. Đối chiếu A07 cho thấy cả 14 khách đều có lượt thử trong tháng 10/2024.

A08 đo khoảng nghỉ đã kết thúc và tính cả lượt lỗi. Để xác định ai đang có dấu hiệu rời bỏ tại ngày chốt, cần so số ngày từ lần chi hợp lệ gần nhất với nhịp chi trước đây của từng khách. Kiểm chứng quy tắc bằng dữ liệu sau ngày cảnh báo trước khi dùng để dự báo.

## A09 · Q13 | Giao dịch giá trị cao bất thường theo ngành

**Mục đích.** Xác định khoản chi vượt mức thông thường của từng MCC để tạo đầu vào cho cảnh báo gian lận.

Trong 146.292 lượt chi dương không ghi lỗi, **7.314 lượt (5,00%)** vượt P95 của chính MCC, tổng giá trị 1.132.519,76 USD (15,03% tổng chi). Cả 109 MCC đều có lượt vượt ngưỡng. Ba mã có nhiều lượt nhất là 5411 (907), 5499 (690) và 5541 (661).

Ngưỡng P95 chọn xấp xỉ 5% phần trên của mỗi phân phối. Ngành nhiều giao dịch thường có nhiều cảnh báo hơn. Không dùng số lượt tuyệt đối để xếp rủi ro ngành. Khi thử cảnh báo thực tế, tính ngưỡng từ lịch sử trước giao dịch và kết hợp tín hiệu cùng thẻ, kênh và địa lý. Chưa có nhãn để đo tỷ lệ báo động giả.

## Nguồn và kiểm tra

- Nguồn chính là 9 file a1–a9 xuất từ pgAdmin. [SQL gốc](../SQL/05_ad_hoc/01_a01_a09.sql) · [Hướng dẫn và quy ước](07_ad_hoc_guide.md) · [EDA](06_eda_report.md).
- Số dòng theo thứ tự A01–A09 là 7, 10, 10, 5.250, 1.313, 32, 7.272, 303 và 7.314. Cả 9 file khớp số dòng tham khảo và không trùng khóa ở cấp phân tích. Chỉ A05 có 12 tỷ lệ trống do mẫu số bằng 0.
- Đối chiếu CSV giao dịch gốc cho mã lỗi A01, tổng Top 10 MCC, thẻ không log, cặp khách–ngày A06, khoảng nghỉ A08 và danh sách ID vượt P95. A02 khớp Top 10 tháng cuối của A07. Kiểm tra A05 ở mức công thức trên file xuất.
- Chi dương gồm MCC 4829, giữ các lượt sau tháng hết hạn theo quy ước EDA. Không đồng nhất chi với doanh thu hoặc xác nhận quyết toán. Chỉ 303/2.000 khách xuất hiện trong log. Hạn chế suy rộng ra toàn danh mục.
- Bản nội bộ có mã khách ở A07. Ẩn mã khách trước khi công bố bên ngoài. Danh sách chi tiết từng giao dịch và hồ sơ thu nhập giữ trong file nguồn.
