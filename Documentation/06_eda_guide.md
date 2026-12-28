# Phase 06 | Khám phá dữ liệu Aurora Bank

> Bản nháp mở rộng A1–G2. Dùng [hướng dẫn E01–E10](06_eda_e01_e10.md) cho phạm vi đã chốt.

**Quyết định cần hỗ trợ.** Tìm nơi có thể tăng chi tiêu, nhóm khách cần giữ chân và dấu hiệu rủi ro cần xác minh. Bắt đầu bằng 6.1, sau đó chọn hướng đào sâu theo bằng chứng. Các số mẫu dưới đây đã chạy trên PostgreSQL 18 tạm từ CSV dự án qua các bước 5.2–5.3. [59 kết quả PASS](05_4_final_validation_results.csv) là bản ghi lại kết quả người thực hiện cung cấp.

## Cách thực hành

1. Mở aurora_bank → Query Tool → Open File → [01_eda.sql](../SQL/04_exploratory_analysis/01_eda.sql). Mỗi câu độc lập, chỉ đọc. Chọn từ SELECT hoặc WITH đến dấu chấm phẩy rồi F5. Không cần COMMIT. Nếu chọn nhiều câu cùng lúc, bạn có thể chỉ thấy kết quả cuối.
2. Xác định đơn vị mỗi dòng trước khi đọc số. Đối chiếu tổng kiểm soát, sau đó xem chênh lệch tuyệt đối, tỷ lệ và số người trong nhóm. Lưu Data Output theo mã truy vấn nếu cần vẽ biểu đồ.
3. Ghi phát hiện bằng mẫu ở 6.8. Tìm một cách giải thích khác và chạy phép so sánh có thể bác bỏ giả thuyết. Chỉ chuyển sang Dashboard khi đã chốt kỳ đo và mẫu số.

**Quy ước chung.** Mặc định toàn kỳ 01/01/2022–31/10/2024. Một log là một lượt thử. Chi là amount dương và không ghi lỗi, hoàn là trị tuyệt đối khoản âm không ghi lỗi. Chi ròng bằng chi trừ hoàn. Tổng chi vẫn gồm chuyển tiền trừ khi ghi riêng. Không có xác nhận quyết toán hay doanh thu phí. Chỉ 303/2.000 hồ sơ có lịch sử. Không điền 0 cho người thiếu lịch sử. Tỷ lệ theo khách, thẻ và giao dịch có mẫu số khác nhau.

## 6.1 | Điều gì làm chi tiêu gần như đi ngang?

| Câu | Thao tác và cách đọc | Tự kiểm tra |
|---|---|---|
| A1 | DATE_TRUNC đưa về tháng, GROUP BY gom mỗi tháng thành một dòng. FILTER chỉ lọc cho từng chỉ số. Vẽ đường chi và ròng, trục ngang là tháng. Nếu cần tỷ lệ lỗi, lấy lỗi / lượt thử | 34 tháng, tổng ròng 6.706.704,55. Chi thấp nhất 02/2023 đạt 196.827,95 và cao nhất 07/2023 đạt 238.987,45. So thêm bình quân ngày vì tháng 2 ngắn |
| A2 | Lọc cùng tháng 1–10 ở cả ba năm. COUNT DISTINCT đếm người một lần, COUNT(*) đếm lượt chi. Tần suất là lượt chia số người có chi. AVG(amount) là giá trị mỗi lượt | Khách × lượt/khách × giá trị/lượt = chi. Dùng số chưa làm tròn khi đối chiếu |
| A3 | LAG lấy số năm trước sau khi đã gộp. YoY = (năm nay / năm trước − 1) × 100. NULLIF tránh chia 0. Năm 2022 không có năm trước nên NULL hợp lệ | So chi, chi trừ 4829 và ròng riêng. Hai chỉ số sau trả lời hai câu hỏi khác nhau |
| A4 | Gộp mỗi khách một dòng rồi chia theo có chi một hoặc hai kỳ. COALESCE chỉ dùng để tính đóng góp vào chênh lệch quan sát. Không suy diễn khách mới hay đã rời bỏ | Tổng cột đóng góp bằng chênh lệch A3. Nhóm không có người sẽ không hiện dòng |

| Tháng 1–10 | Khách có chi | Lượt chi | Lượt/khách | Giá trị/lượt | Tổng chi | Chuyển tiền | Hoàn | Ròng |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 2022 | 303 | 43.048 | 142,07 | 51,58 | 2.220.413,13 | 166.300 | 240.266 | 1.980.147,13 |
| 2023 | 302 | 43.157 | 142,90 | 51,37 | 2.216.836,23 | 169.180 | 244.971 | 1.971.865,23 |
| 2024 | 301 | 42.905 | 142,54 | 51,66 | 2.216.262,61 | 172.900 | 243.728 | 1.972.534,61 |

**Kết luận mẫu.** Cùng kỳ 2024 giảm 252 lượt nhưng giá trị mỗi lượt tăng khoảng 0,29. Tổng chi giảm 573,62 (0,026%). Sau khi tách riêng 4829, phần còn lại giảm 4.293,62. Chuyển tiền tăng 3.720 đã bù phần lớn mức giảm. Hoàn tiền giảm 1.243 nên chi ròng tăng 669,38. Với 301 khách chi cả hai kỳ, tổng chi giảm 163,37. Một khách chỉ có chi kỳ 2023 đóng góp −410,25 vào chênh lệch. Không có nhóm chỉ chi kỳ 2024. Không kết luận ngân hàng mất khách.

**Đào sâu kế tiếp.** Xếp hạng mức thay đổi tuyệt đối theo MCC trong tháng 1–10 hai năm. Cộng chênh lệch các mã ngoài 4829 phải ra −4.293,62. Với ngành giảm nhiều nhất, tách số người, tần suất và giá trị/lượt. Không lấy bảng xếp hạng toàn kỳ của C1 để giải thích biến động cùng kỳ.

## 6.2–6.7 | Hướng dẫn từng nhóm truy vấn

| Bước | Cách thực hiện | Mốc đọc kết quả và bước tiếp |
|---|---|---|
| 6.2 · B1 | Lấy danh sách khách có log duy nhất rồi LEFT JOIN hồ sơ. So số khách có log / tổng hồ sơ theo điểm. Vẽ thanh tỷ lệ kèm số khách | Poor 5/81, Good 158/931. Chênh lệch bao phủ ảnh hưởng Q14. 236 người sinh từ 1997 không có log, chỉ mô tả hồ sơ nhóm này |
| 6.2 · B2 | NTILE chia 2.000 hồ sơ theo thu nhập giảm dần, nhóm đầu có 200 người. So trung vị và trung bình tổng chi mỗi người có chi trong 11/2023–10/2024 | 23/200 có chi, cả 23 đủ 12 tháng. Trung vị 12.775,50 so với 7.000,07 của 278 người có chi còn lại. Có 275/278 cũng đủ 12 tháng. Thử so biến động chi tháng và lỗi để thiết kế VIP Care. Thu nhập cao chưa chứng minh tài sản ròng cao |
| 6.3 · C1 | Xếp Top 10 MCC theo chi. SUM(SUM(...)) OVER () dùng tổng của tất cả mã trước LIMIT. So lượt, số người và giá trị mỗi lượt | 5541 chiếm 8,40%, 4829 chiếm 7,64%. Vẽ thanh ngang, ghi rõ mẫu số trước khi bỏ chuyển tiền. Phân tích P95 riêng ở Q13 |
| 6.3 · C2 | So tháng 11–12 năm 2022 và 2023 theo 50 bang Mỹ. Chọn Top 10 theo tổng hai kỳ, loại ONLINE, DC, quốc gia và thiếu bang | CA từ 53.500,36 lên 58.879,51. Đây là vị trí merchant. Thiếu 11–12/2024. Không suy ra GPS khách. Có thể mở rộng sang ma trận bang × MCC |
| 6.4 · D1 | Gộp tiền theo mã thẻ trước khi ghép danh mục. AVG chỉ tính thẻ có chi. So thanh tổng và thanh bình quân riêng | Debit 524 thẻ có chi, bình quân 8.315,31. Credit 297 thẻ, bình quân 9.908,00. Debit dẫn tổng, Credit dẫn bình quân |
| 6.4 · D2 | Chỉ xét khách chi cả Credit và Debit. Tách Debit (Prepaid). So trực tiếp hai giá trị của mỗi khách | 93/155 khách chi Credit cao hơn Debit. Kiểm tra thêm theo điểm ≥740 và tần suất thấp. Q4 đếm thương hiệu trên toàn danh mục |
| 6.5 · E1 | Lấy ngày có log cuối mỗi khách, trừ ngày chốt 31/10/2024. Dùng mọi lượt, kể cả lỗi. Ngưỡng thử 30/60/90 ngày | 300 dưới 30, 1 từ 30–59, 0 từ 60–89, 2 từ 90. Nhóm 0 không hiện dòng. Tách khoảng vắng cuối kỳ khỏi khoảng nghỉ giữa hai lượt Q12 |
| 6.5 · E2 | Tính lần chi cuối theo thẻ rồi dùng MAX OVER theo chủ trước khi lọc các thẻ vắng chi 02–31/10 | 109 thẻ thuộc 90 người, 87 người còn chi thẻ khác. Thử lại ở các mốc cũ và đo quay lại sau 30 ngày. Q9 cần lịch sử toàn vòng đời để xác nhận chưa từng dùng |
| 6.6 · F1 | So trung vị và trung bình tỷ số nợ trên thu nhập năm theo nhóm điểm. Dùng cả 2.000 người. Giá trị đã nhân 100 | Trung vị Fair 166,31%, Good 133,15%. Không áp ngưỡng DTI tháng hay kết luận nợ xấu. Q8 tính riêng chi Credit 30 ngày trên tổng hạn mức mỗi chủ, mẫu 0 bỏ trống |
| 6.7 · G1 | GROUP BY kênh và loại thẻ. Tỷ lệ PIN trên tổng lượt nhóm. So cả số lỗi và tỷ lệ. Vẽ ma trận có cỡ mẫu | Swipe Prepaid có 10/1.586 (0,631%), Swipe Debit có 89/16.935 (0,526%). Ưu tiên kiểm tra theo merchant và tháng. Chưa biết lượt nào yêu cầu PIN |
| 6.7 · G2 | So hai nhóm sau và không sau tháng hết hạn theo số lượt và tổng chi dương không lỗi | 68,20% giá trị nằm sau tháng hết hạn ghi nhận. Kiểm tra gia hạn trước khi gán rủi ro. Phân tích nhiều bang, chuỗi lỗi khác nơi và giao dịch cực trị qua Q10, Q13 và kiểm tra bổ sung |

## 6.8 | Chốt phát hiện và chuyển sang Ad Hoc

Mỗi phát hiện giữ một dòng theo mẫu dưới đây. Dùng số thực tế từ pgAdmin khi chốt. Tách quan sát khỏi giả thuyết nguyên nhân.

| Mã | Phạm vi và bằng chứng | Điều chưa biết | Phép kiểm tiếp | Người dùng |
|---|---|---|---|---|
| A3 | Tháng 1–10/2024 so cùng kỳ, chi ngoài 4829 giảm 4.293,62 | Ngành nào đóng góp lớn nhất? | Phân rã theo MCC | Marketing |
| E2 | 87/90 chủ thẻ vắng chi vẫn chi thẻ khác | Có thay thẻ hay chỉ đổi thói quen? | Lịch sử tái phát hành và tổng chi theo chủ | Đội thẻ |
| G1 | Swipe Debit có 89 lỗi PIN toàn kỳ | Có tập trung ở vài merchant? | So merchant tương đồng, cùng tháng và kênh | Vận hành |

Chốt 3–5 phát hiện có bằng chứng cho mỗi trang nếu dữ liệu hỗ trợ. Ghi cả giới hạn khi không đủ dữ liệu. Không đưa ID cá nhân, số thẻ, CVV hay địa chỉ vào đầu ra chia sẻ. Tái sử dụng kết quả cho Q4, Q6, Q8, Q9, Q10, Q11, Q12, Q13, Q14. Đầu ra giai đoạn sau gồm bốn trang Marketing, Risk, Card Engagement và Merchant/Experience, ba hành động PIN và hai chiến lược giữ chân cần thử nghiệm.
