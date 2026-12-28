# Aurora Bank | Từ dấu hiệu trong dữ liệu đến quyết định kinh doanh

**Kết luận cho Ban điều hành.** Cần xác minh phạm vi nhật ký trước khi lập danh sách đóng thẻ. Trong số 90 khách có ít nhất một thẻ từng chi nhưng vắng chi 30 ngày, **87 người vẫn chi bằng thẻ khác**. Ba khách còn lại đáng rà soát theo lịch sử của từng người. Dữ liệu hiện tại chưa cho biết lý do họ dừng giao dịch.

**Phạm vi.** 01/01/2022–31/10/2024. Báo cáo khám phá trước bước làm sạch. Kết quả lấy từ bốn CSV gốc, đối chiếu với PostgreSQL 18 trong môi trường thử riêng. [Mở SQL A–M](../SQL/02_data_profiling/06_q9_q12.sql) trong pgAdmin, bôi đen từ WITH đến hết từng câu và nhấn F5. Đọc A → F → G → H → K trước. [Kiểm tra cơ bản](../SQL/02_data_profiling/05_quick_checks.sql) và [kiểm tra thẻ](../SQL/02_data_profiling/04_cards_data_profiling.sql) cung cấp các mốc còn lại.

## 1. Tách ba câu hỏi thường bị gộp vào “khách bỏ dùng”

| Câu hỏi | Đơn vị và cách đo | Kết quả | Quyết định |
|---|---|---|---|
| Q9. Đã mở hơn hai năm và chưa từng giao dịch? | Theo mã thẻ. Tuổi dùng tháng mở tài khoản. Kiểm mọi log, kể cả lỗi | 6.146/6.146 đủ tuổi, tháng mở muộn nhất 02/2020. Tệp bắt đầu 01/2022, thiếu phần đầu vòng đời **của mọi thẻ** | Số thẻ chưa từng dùng từ lúc mở **chưa xác định**. Chưa đủ căn cứ đóng thẻ |
| Thẻ từng dùng rồi vắng? | Trong 896 thẻ có log, so 02–31/10/2024 với lịch sử trước đó | 790 có log, 106 vắng log. Nếu xét chi dương không ghi lỗi, 787 có chi, 109 vắng chi | Chọn định nghĩa theo mục tiêu vận hành hay chi tiêu. Ba thẻ chênh lệch ghi nhận 2 lượt hoàn và 1 lượt lỗi |
| Q12. Khách từng nghỉ rồi quay lại? | Mọi thẻ của khách, sắp theo giờ, lấy khoảng lớn nhất giữa hai log liền kề | 14/303 có khoảng nghỉ >720 giờ, dài nhất 61 ngày 18 giờ 24 phút. Cả 14 có log trong 30 ngày cuối | Dùng để hiểu nhịp quay lại. Nếu tính riêng chi dương không ghi lỗi, 19/303 và cả 19 vẫn có chi trong kỳ cuối |
| Khách đang vắng ở cuối kỳ? | Ngày chốt trừ ngày cuối thấy log trên bất cứ thẻ nào, chỉ xét khách đã từng có log | 3/303 vắng ít nhất 30 ngày. Cả ba không nằm trong 14 khách kể trên | Xem lịch sử bình thường, hiệu lực thẻ và độ đầy đủ của tệp trước khi đề xuất chăm sóc |

**Quy ước đề xuất.** Một log là một lượt thử. Khoản chi ở đây là số tiền dương không ghi lỗi. Ô lỗi trống chưa chứng minh đã quyết toán. Mốc 30 ngày là cửa sổ rà soát thử, không phải định nghĩa rời bỏ đã được ngân hàng xác nhận. Q12 dùng dấu **>** theo đề, giữ giờ và phút của nguồn chưa biết múi giờ. Nếu bỏ giờ rồi trừ ngày lịch, kết quả còn 13 và 18 khách (B so với G). Khoảng từ giao dịch cuối tới ngày chốt vẫn đang mở nên đo riêng.

### Q9 | Bắt đầu từ mức bao phủ, sau đó mới tìm thẻ cần rà soát

| Nhóm theo A | Thẻ | Chủ thẻ | Cách đọc |
|---|---:|---:|---|
| Có log | 896 | 303 | 14,58% danh mục có log. Cần biết trạng thái còn hiệu lực trước khi tính tỷ lệ hoạt động thực |
| Thẻ vắng log, chủ cũng vắng | 5.006 | 1.697 | Kiểm tra điều kiện trích xuất trước. Cả 1.500 khách ID từ 500 trở lên đều không có log (I) |
| Thẻ vắng log, chủ có log trên thẻ khác | 244 | 172 | So danh mục thẻ, lần kích hoạt, tái phát hành và quyền lợi. 239 có tháng hết hạn trước 10/2024, chỉ 5 còn lại theo trường này |

Hai nhóm cuối cộng thành 5.250 thẻ vắng log. 172 chủ ở dòng cuối đã có mặt trong 303 chủ ở dòng đầu. Không cộng số chủ giữa các dòng. Mô tả nêu khoảng 1,3 triệu lượt, tệp có 157.224. Hỏi đội dữ liệu về điều kiện lọc ID, ngày, trạng thái, thẻ và mức đầy đủ của từng khách. ID có thể liên quan quy tắc chọn mẫu, chưa biết cơ chế.

Ngay cả khi chỉ còn 5 thẻ để kiểm tra theo hạn ghi nhận, **không dùng 5 làm kết quả Q9**. Có tới 106.870 lượt sau tháng hết hạn trên 854 thẻ. Cần lịch sử gia hạn, ánh xạ thẻ cũ–mới, ngày kích hoạt, đóng, khóa và nhật ký từ lúc mở. Khi có đủ, chỉ xét thẻ còn mở, không có bất kỳ lượt nào từ ngày phát hành trong lịch sử đầy đủ. Tách nhóm từng thử nhưng thất bại. Chuyển danh sách mã nội bộ sang Cards Operations để rà soát theo quy trình riêng.

### Tại sao giảm sử dụng? Kiểm tra từng giả thuyết

| Giả thuyết | Bằng chứng thuận hoặc nghịch | Kiểm tra để quyết định |
|---|---|---|
| Khách ưu tiên thẻ khác | F cho thấy 109 thẻ vắng chi thuộc 90 khách. Chủ của 106 thẻ vẫn chi trên thẻ khác, tương ứng 87/90 khách. 106 ở đây và 106 thẻ vắng log là hai tập khác nhau | So tỷ trọng, số ngày có chi và tổng chi của cùng khách trước và sau. Xác minh có thay thẻ. Còn dùng thẻ khác chưa chứng minh đã chuyển chi tiêu |
| Chu kỳ dùng thẻ thưa | E cho thấy 125 thẻ có log trước 02/09, vắng suốt 02/09–01/10. Sau đó 55 thẻ có log trở lại trong 02–31/10, tức 44%. Ở ngày chốt, 106, 70, 61 thẻ từng có log lần lượt vắng ít nhất 30, 60, 90 ngày (C) | Lặp lại ở nhiều mốc, đo quay lại trong 30 ngày kế tiếp. Không lấy một tháng làm tỷ lệ quay lại chung. Không dùng kỳ chưa quan sát đủ 30 ngày tiếp theo |
| Lỗi khiến khách bỏ thẻ | D cho thấy 0/106 thẻ vắng log có lỗi ở thời điểm cuối trước 02/10. 14/789 thẻ đã có log trước đó và tiếp tục có log gặp lỗi ở mốc tương ứng. Một thẻ có nhiều lượt cùng phút. Một thẻ chỉ xuất hiện từ 02/10 nên không có kỳ trước để so | Chưa thấy dấu hiệu lỗi ngay trước khi dừng. So lịch sử lỗi lặp trong 30–90 ngày trước mốc với nhóm tương đồng về tần suất, thâm niên và loại thẻ. Kiểm tra log hỗ trợ |
| Hết hạn, đóng, khóa hoặc thiếu dữ liệu | Toàn bộ 109 thẻ vắng chi có hạn ghi trước tháng 10, nhưng 746/787 thẻ có chi cũng vậy | Xác minh nguồn ngày hết hạn trước. Đối chiếu trạng thái thẻ, log thay thế, ngày cuối nguồn còn bao phủ và lý do hủy |
| Phí, ưu đãi kém hoặc chuyển ngân hàng | Không có biến về phí, ưu đãi, ngân hàng khác hay lý do ngừng | Cần lịch sử gói sản phẩm, khiếu nại, khảo sát hoặc lý do đóng. Chỉ coi đây là giả thuyết |

### Ba trường hợp cần xác minh ở cấp khách

H và K gộp tất cả thẻ của mỗi khách. Mỗi người chỉ có một mã thẻ phát sinh log trong tệp. Các cột 30 ngày được tính ngược từ lần cuối riêng của từng người, tính cả lần đó.

| Số ngày vắng đến 31/10 | Số lượt toàn kỳ | Khoảng nghỉ dài nhất trước đó | Lượt trong 30 ngày đến lần cuối | Lượt lỗi trong 30 ngày đó | Ưu tiên |
|---:|---:|---|---:|---:|---|
| 32 | 368 | 15 ngày 6 giờ 24 phút | 10 | 0 | Kiểm tra sớm vì khoảng vắng đã hơn gấp đôi nhịp nghỉ dài nhất |
| 614 | 104 | 23 ngày 6 giờ 31 phút | 4 | 0 | Kiểm tra trạng thái tài khoản và đứt lịch sử từ 2023 |
| 824 | 40 | 18 ngày 6 giờ 34 phút | 4 | 0 | Kiểm tra thời gian bao phủ từ 2022 trước khi xét chiến dịch |

Với ba trường hợp, ưu tiên rà soát từng hồ sơ trong môi trường nội bộ. Chưa đủ mẫu để suy rộng yếu tố gây rời bỏ. Nếu xác minh còn hoạt động và được phép liên hệ, thử hỗ trợ theo lý do thực tế, đo số khách quay lại có chi trong 30 ngày và khiếu nại. Chưa thể tính kết quả sau 31/10/2024.

## 2. Những phát hiện nên đưa lên báo cáo điều hành

| Thông điệp | Bằng chứng | Quyết định cần hỗ trợ |
|---|---|---|
| Giá trị chi gần như đi ngang trong tệp | Cùng tháng 1–10, năm 2022 đạt 2.220.413,13, năm 2023 đạt 2.216.836,23 và năm 2024 đạt 2.216.262,61. Năm 2024 giảm 573,62 so với cùng kỳ 2023, khoảng 0,026% (M) | Phân rã số khách có chi × lượt chi mỗi khách × giá trị bình quân mỗi lượt. So cùng tập khách và tách chuyển tiền trước khi giải thích xu hướng |
| Debit dẫn đầu về giá trị | Debit 4.357.220,36, Credit 2.942.676,49, Debit (Prepaid) 233.990,70 (J) | Tách số lượt, số chủ và số tiền. Không suy ra khách thích Debit chỉ từ số thẻ hoặc tổng tiền |
| Định nghĩa sức mua có thể làm thay đổi xếp hạng | MCC 5541 dẫn đầu với 632.671,41. MCC 4829 chuyển tiền đứng thứ hai với 575.740,00. MCC 5411 đạt 490.558,89 | Trình bày cả tổng chi dương và kịch bản bỏ riêng 4829, khi đó còn 6.958.147,55. Rà lại các MCC tài chính khác trước khi gọi là chi tiêu mua sắm |
| Có nhóm thu nhập cao chi đều để nghiên cứu | 200 người thuộc top 10% thu nhập toàn danh mục. 23 có log, cả 23 chi đủ 12 tháng từ 11/2023–10/2024 (I) | Có thể lập nhóm nghiên cứu VIP Care. Ngưỡng 9/12 hay 12/12 chưa phân biệt được 23 người này. So thêm biến động chi và xu hướng. 177 người khác thiếu log. Không suy ra tài sản ròng |
| Lỗi PIN cần tách khỏi thiếu số dư | 2.738/157.224 lượt có lỗi, 18 lượt đa lỗi. Insufficient Balance 1.773, Bad PIN 395. Sau 395 mốc Bad PIN, 1 mốc có lỗi PIN tiếp và 97 mốc có chi trên cùng thẻ trong 24 giờ (L) | Không suy ra các trường hợp còn lại bỏ giao dịch. Chưa biết có thử lại đúng đơn hàng, merchant hay lần thanh toán. Điều tra cùng merchant và thiết bị trước khi sửa quy trình |
| Rủi ro tín dụng và rủi ro giao dịch cần tiêu chí riêng | 26 thẻ Credit hạn mức 0 thuộc 25 người. Có 432 lượt trên 3 thẻ này. Trong 30 ngày cuối có 14 lượt chi, 8 thuộc khách có tổng hạn mức Credit bằng 0 | Giữ khoản chi, trả NULL khi mẫu bằng 0. Chưa có kết quả trả nợ, dư nợ sao kê hay nhãn gian lận để đánh giá khả năng vỡ nợ hoặc độ chính xác cảnh báo |

**Mốc kiểm soát.** 146.292 khoản dương không ghi lỗi tổng 7.533.887,55, trừ 827.183,00 hoàn không ghi lỗi còn 6.706.704,55. Tổng có dấu gồm cả lỗi 6.874.483,49 chỉ để đối soát. Không coi chi tiêu là doanh thu thực nhận. Giữ dữ liệu nguồn đầy đủ, chưa ra quyết định thay đổi hạn mức.

## 3. Đối chiếu toàn bộ yêu cầu trong hai tài liệu

Nguồn gồm [Đề bài](../Docs/Đề%20bài.docx) và [Mô tả cùng câu hỏi](../Docs/mô%20tả%20và%20đề%20bài,%20câu%20hỏi%20dữ%20liệu.txt). Đã đọc toàn bộ nội dung, kể cả ảnh DTI ở đoạn 10. Số đoạn tính từ đầu Word, số dòng TXT tính cả dòng trống.

- Word 1–7 và TXT 1–39 đặt vai trò phân tích tài chính cho ngân hàng bán lẻ Mỹ, phục vụ hai mục tiêu tăng chi qua thẻ và kiểm soát rủi ro. Giữ cả hai hướng cá nhân hóa và kiểm tra giao dịch. Phần mở đầu, ví dụ, lời dẫn và gợi ý trình bày được dùng làm bối cảnh. Không coi các ví dụ về merchant, Gen Z, vay vốn hay gian lận là sự việc đã xảy ra.
- Word 8–18 và TXT 41–47 mô tả mô hình và bốn chỉ số cốt lõi. Thực tế có thêm bảng tra MCC, loại Debit (Prepaid), thu nhập theo năm và tọa độ nơi ở. Tỷ lệ không ghi lỗi 154.486/157.224 = 98,26% là chỉ báo thay thế. CLV theo đề là tổng chi quan sát theo phân khúc, chưa tính lợi nhuận, chi phí hay giá trị tương lai. Giữ tuổi gốc, quy ước tổng thẻ mọi loại và các quyết định [4.1](04_1_users_data_profiling.md), [4.2](04_2_cards_data_profiling.md).
- TXT 48–51 nêu ba vấn đề cần xử lý. Theo dõi hạn mức qua Q8, thẻ không hoạt động qua Q9 và Q12. Với chuỗi lỗi khác địa điểm, thử cờ từ hai lượt liên tiếp có lỗi trên cùng thẻ tại hai địa điểm merchant xác định khác nhau trong 60 phút. Xếp toàn bộ lượt trước khi xét lỗi để tránh bỏ sót lượt xen giữa. Tách thời điểm đồng phút, online và thiếu địa điểm. Thử lại 15/30/60 phút, kiểm số cảnh báo, so với Q10 và Q13. Đây là giả định nghiên cứu sau giao dịch, chưa có nguồn thời gian thực hay nhãn xác nhận thẻ bị đánh cắp.

### 10 câu chiến lược · Word 19–32

| Mã | Câu hỏi cần trả lời cho ban giám đốc | Phạm vi, phân tích tiếp và giới hạn |
|---|---|---|
| S1 | Ai thuộc nhóm thu nhập cao? Gen Z khác trung niên thế nào? | So tuổi gốc, giới, thu nhập, điểm và nợ của top 10% với phần còn lại. Có 236 hồ sơ sinh từ 1997 và 0 người có log trong nhóm này. Có thể so hồ sơ, chưa so được chi tiêu Gen Z. Định nghĩa trung niên trước khi so |
| S2 | MCC nào dẫn đầu và nhóm nào hay gặp lỗi? | So tỷ trọng chi theo mã, tách chuyển tiền. So tỷ lệ lỗi theo cùng kênh, loại thẻ, tháng và quy mô. Muốn gộp Shopping/Travel cần bảng ánh xạ. Giữ riêng 3722 và 4112 cùng mô tả Passenger Railways |
| S3 | Credit hay Debit được dùng nhiều? Ai điểm cao nhưng ít dùng Credit? | Đối chiếu lượt, giá trị, chủ thẻ, số ngày chi. Thử điểm ≥740. Trong 640 hồ sơ có 454 chủ Credit, 71 có log, 67 có chi Credit. Xác minh 4 trường hợp còn lại và phân vị tần suất thấp trong nhóm từng chi. Kiểm tra hạn, tỷ lệ chi và nợ trước khi cân nhắc ưu đãi |
| S4 | Vùng nào có sức mua lớn, nhất là cuối năm? | Dùng thành phố + bang của merchant, tách online và quốc gia. So tháng 11–12/2022 với 11–12/2023. Không có cuối năm 2024, GPS giao dịch hoặc GPS khách khi quẹt. 138 lượt Chip ghi thành phố ONLINE cần gắn cờ |
| S5 | Ai phù hợp VIP Care? | Xếp thu nhập trên 2.000 người trước, kiểm đều đặn trên 12 tháng và hướng tăng giảm. Tách khách thu nhập cao chỉ thấy chi Debit với khách có Credit ít dùng. Cần mã nghiệp vụ xác định rút tiền và thẩm định riêng nếu đề xuất vay |
| S6 | Ai có DTI >40% đồng thời điểm thấp? | Ảnh dùng tổng nợ hằng tháng / tổng thu nhập hằng tháng × 100%. Thiếu khoản trả nợ tháng. Theo quyết định 4.1, tính tổng nợ / thu nhập năm khi thu nhập dương và định dạng % một lần. Phân bố theo điểm. Không áp ngưỡng 40% cho tỷ số này |
| S7 | Giao dịch lớn hoặc khác thói quen ở đâu? | Q10, Q13 và chuỗi lỗi, so bang merchant với lịch sử trước đó của khách. Với mô phỏng cảnh báo, chỉ dùng dữ liệu có trước giao dịch. Dùng danh sách rà soát, chưa kết luận gian lận |
| S8 | Lỗi tập trung vào nhóm thẻ hay khách nào? | Đếm số lượt và số người bị ảnh hưởng, tỷ lệ theo kênh × loại thẻ × nhóm điểm. Đối chiếu merchant, tháng, lỗi lặp, cỡ mẫu và tỷ lệ nền. Thiếu mã thiết bị và cờ yêu cầu PIN |
| S9 | Danh mục điểm tín dụng và mức chi so với hạn mức ra sao? | Q3, Q8, Q14. Tách mức chi vượt hạn mức ghi nhận với khoản nợ quá hạn. Cần sao kê, dư nợ, ngày đến hạn và thanh toán thực để báo quá hạn |
| S10 | Có nên đổi hạn mức cho khách tăng thu nhập đã tất toán? | Một ảnh chụp hồ sơ chưa xác định được cả hai điều kiện. Đề xuất quy trình xác minh thu nhập hai kỳ, sự kiện tất toán, nghĩa vụ hiện tại và lịch sử quá hạn rồi chuyển thẩm định. Tổng nợ 0 chưa chứng minh đã trả hết nợ cũ |

### 15 câu ad hoc · TXT 52–69

Đề xuất nâng từ 8 lên **9 chuyên đề** bằng cách thêm Q9 có điều kiện. Những dòng ghi “Dashboard” hoặc “Đối soát” vẫn có đầu ra. Bảng này xác định phạm vi, chưa triển khai toàn bộ truy vấn ad hoc.

| Câu | Đầu ra và cách đo | Vị trí |
|---|---|---|
| Q1 | 55.507 lượt năm 2023 gồm lỗi, kiểm với tổng 12 tháng (M) | Đối soát |
| Q2 | Top 5 thành phố theo số lượt, kèm tổng tiền có dấu và chi không lỗi. Phân biệt thành phố cùng tên bằng bang, tách ONLINE | Dashboard |
| Q3 | Số và tỷ trọng khách theo 300–579 Poor, 580–669 Fair, 670–739 Good, 740–799 Very Good, 800–850 Excellent | Dashboard |
| Q4 | Số thẻ từng thương hiệu Visa, Mastercard, Amex, Discover và tỷ trọng trên 6.146 thẻ để đàm phán | SQL |
| Q5 | Tỷ lệ lượt lỗi và số lượt theo từng mã. Khi tách 18 lượt đa lỗi có 2.756 cặp lượt–mã trên 2.738 lượt. Không cộng tiền sau tách | Dashboard |
| Q6 | Top 10 khách theo tổng chi dương không ghi lỗi trong một tháng chọn được, kèm giới và thu nhập năm trong bảng phân tích nội bộ. Báo cáo dùng nhóm thu nhập | SQL |
| Q7 | Top 10 MCC theo chi dương không ghi lỗi, loại hoàn, hiện riêng chuyển tiền | Dashboard |
| Q8 | 02–31/10/2024, chi Credit từng khách / tổng hạn mức Credit ghi nhận mỗi thẻ một lần. Mẫu bằng 0 trả NULL. Tách khách thiếu log và ảnh hưởng các thẻ hạn mức 0 | SQL |
| Q9 | Danh mục thẻ trên hai năm vắng log theo mức bao phủ và chủ có dùng thẻ khác. Chưa có lịch sử toàn vòng đời để bàn giao danh sách đóng | SQL có điều kiện |
| Q10 | Khách–ngày có ≥3 bang Mỹ khác nhau theo giờ nguồn, số bang, lượt, tổng tiền và mã khách nội bộ. Phân biệt nhiều thẻ của một khách với một thẻ. Chuẩn hóa bang và tách DC theo quy ước đã ghi | SQL |
| Q11 | Bảng khách–tháng 11/2022–10/2024, chi tháng và lũy kế. Mang số đầu kỳ quan sát từ 01–10/2022 nếu tính lũy kế từ trước. Phân biệt tháng không chi với tháng không được quan sát | SQL |
| Q12 | Theo G, lấy khoảng nghỉ lớn nhất mỗi khách từ các lượt liền kề, lọc >720 giờ. Báo thêm khoảng vắng cuối kỳ theo H | SQL |
| Q13 | Median, P95 theo mã trên khoản chi dương không ghi lỗi, cờ >P95, kèm cỡ mẫu. Tách mô tả toàn kỳ và mô phỏng cảnh báo dùng lịch sử | SQL |
| Q14 | Năm nhóm điểm, thu nhập năm bình quân đếm mỗi khách một lần, chi tháng bình quân trên khách có phạm vi quan sát tương đương. So độ phủ và tương quan ở cấp khách. Không kết luận từ 5 trung bình nhóm | SQL |
| Q15 | Ma trận 10 bang × 10 MCC, chọn hai danh sách theo tổng chi riêng trước khi giao nhau. Ô là tổng chi cùng bộ lọc địa lý | Dashboard |

## 4. Đề xuất bốn trang Power BI · Word 33–37

| Trang | Quyết định và cách đọc từ trái qua phải |
|---|---|
| 1. Marketing và VIP | Từ 2.000 hồ sơ đến 303 khách có lịch sử. So chi cùng kỳ, phân khúc theo điểm và thu nhập, sau đó xem 200 → 23 → 23 khách đủ 12 tháng. Tách quy mô danh mục khỏi mẫu có giao dịch |
| 2. Rủi ro tín dụng | Phân bố điểm, nợ trên thu nhập năm, chi Credit 30 ngày / hạn mức, số mẫu bằng 0, độ phủ. Hiện rõ dữ liệu còn thiếu cho nợ quá hạn và đề xuất hạn mức |
| 3. Sử dụng thẻ và giữ chân | Hai nhánh riêng theo thẻ và theo khách. Thẻ vắng chi → chủ có chi thẻ khác → lịch sử khoảng nghỉ → trở lại. So 30/60/90 ngày. Không hiển thị ba hồ sơ nhỏ ở mức có thể nhận diện |
| 4. Merchant, trải nghiệm và cảnh báo | Tỷ trọng MCC, địa bàn, lỗi theo kênh, số người bị ảnh hưởng, thẻ lặp lỗi, nhiều bang và vượt P95. Tách lớp cảnh báo khỏi chỉ số chi tiêu |

Drill-down từ toàn danh mục → phân khúc thu nhập hoặc điểm → loại thẻ → kênh / MCC theo ngữ cảnh. Hiện tử số, mẫu số, kỳ và mức bao phủ sau lọc. Chặn chi tiết nhóm nhỏ có nguy cơ nhận diện. Không đưa số thẻ, CVV, tọa độ nhà, địa chỉ, ID gốc hay bảng danh sách cá nhân vào báo cáo chia sẻ. Lọc theo ngày phải giữ lịch sử trước kỳ khi tính Q9, Q11 và Q12.

### Ba thử nghiệm giảm lỗi PIN

1. **Sản phẩm thẻ** thử hướng dẫn hỗ trợ PIN an toàn tại luồng Swipe. Swipe có 102/27.327 lượt, 0,373%, so với 293/112.114 lượt Chip, 0,261%. Đo lỗi trên 1.000 lượt theo cùng kênh, thay mẫu số bằng lượt yêu cầu PIN khi có cờ.
2. **Vận hành** ưu tiên kiểm tra merchant có số lỗi Chip cao và tỷ lệ cao kéo dài sau khi so cùng quy mô. Kiểm tra thiết bị, nội dung hướng dẫn, thử thay đổi tại nhóm điểm bán. So tỷ lệ với điểm bán tương đồng.
3. **Chăm sóc** thử hỗ trợ qua kênh xác thực cho nhóm gặp lỗi nhiều ngày sau khi kiểm tra lịch sử. 98 thẻ có lỗi PIN lặp trong 34 tháng nhưng chỉ 1/395 mốc lặp trong 24 giờ. Ưu tiên đo tái lỗi trong 30 ngày và tỷ lệ phát sinh chi sau hỗ trợ so với nhóm quy trình hiện hành.

### Hai thử nghiệm giữ chân khách thu nhập cao

1. **VIP Care** theo dõi mức giảm số ngày có chi so với lịch sử cá nhân, kiểm tra đổi thẻ trước khi hỗ trợ. Đo tỷ lệ còn chi sau 90 ngày, khiếu nại và sự thay đổi so với nhóm tương đồng.
2. **Marketing** thử quyền lợi theo nhóm MCC mua sắm thường dùng, loại chuyển tiền ra khỏi lựa chọn ưu đãi. Đo chi tăng thêm sau hoàn tiền, chi phí ưu đãi và mức sử dụng. Với 23 hồ sơ quan sát được, ưu tiên thí điểm và mở rộng dữ liệu trước khi suy rộng.

### Việc ưu tiên trước khi làm sạch

1. Đội dữ liệu xác nhận quy tắc trích xuất và tính đầy đủ của từng khách. Đội thẻ xác nhận khóa liên kết sau gia hạn và thời điểm thông tin hạn mức có hiệu lực.
2. Giữ riêng lịch sử lượt thử, chi dương, hoàn, lỗi và bảng mã lỗi. Tạo chỉ tiêu ở cấp thẻ và khách độc lập, kiểm lại tổng sau nối. Xác minh múi giờ, đơn vị tiền, trạng thái duyệt và quy tắc chuyển tiền.
3. Thống nhất cách trình bày Q9, định nghĩa Q12, ngưỡng ít dùng và tiêu chí VIP trước khi xây mô hình. Chỉ tiêu nào thiếu dữ liệu thì gắn nhãn giới hạn ngay tại biểu đồ. Không cần chờ câu trả lời về DTI để tiếp tục xử lý các trường đã có định nghĩa.
