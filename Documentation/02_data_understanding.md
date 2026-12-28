# Aurora Bank | Hiểu dữ liệu trước khi làm sạch

**Kiểm tra ngày 18/12/2026** · Phạm vi gồm bốn CSV, bốn dictionary và 34 tháng giao dịch từ 01/01/2022 đến 31/10/2024. Kết quả phản ánh bản trích xuất hiện có. Chưa sửa CSV hay áp dụng quy tắc làm sạch vào cơ sở dữ liệu dự án.

## 1. Đọc kết quả như thế nào?

Ba câu hỏi cần trả lời trước khi sửa dữ liệu là **điều gì được ghi nhận, điều gì có thể bị thiếu và quyết định nào sẽ sai nếu xử lý nhầm**. Một lượt Bad PIN là sự kiện nghiệp vụ cần giữ. Một lượt chứa hai mã lỗi cần đổi cách đếm. Hạn thẻ mâu thuẫn với ngày giao dịch cần có cờ để kiểm tra.

Đã chạy [14 truy vấn kiểm tra](../SQL/02_data_profiling/01_profile_aurora.sql) bằng PostgreSQL 18.3 ở chế độ độc lập, trên bản tạm chỉ chứa các cột cần thiết. Tệp SQL dành cho PostgreSQL 16 trở lên, dùng bốn bảng cùng tên và tên cột như CSV, kiểu đầu vào `text`. Các truy vấn chỉ đọc và trả kết quả tổng hợp. Đây là kiểm tra chất lượng phục vụ 8 câu ad hoc đã chọn.

| Chạy theo thứ tự | Câu hỏi kiểm tra | Điều cần làm khi kết quả bất thường |
|---|---|---|
| 01–02 | Khóa có thiếu, trùng, không ghép được hoặc sai chủ thẻ không? | Kiểm lại nguồn và cấp ghi nhận trước khi ghép. Không xóa tự động |
| 03–04 | Đọc được ngày, tiền, tháng mở, hạn thẻ và điểm hay không? | Liệt kê trường không hợp lệ, xác nhận quy tắc chuyển kiểu trước các phép ép kiểu ở phần sau |
| 05–07 | Mô tả cột có khớp dữ liệu không? Khách nào và tháng nào được ghi nhận? | Kiểm điều kiện trích xuất, thời điểm chốt và mẫu số |
| 08–09 | Không có log, không chi gần đây và hết hạn khác nhau thế nào? | Đối chiếu lịch sử chủ thẻ và hiệu lực theo tháng. Không suy ra thẻ bị bỏ từ một tệp |
| 10–12 | Số tiền nào thuộc chi tiêu? Một lượt có thể sinh mấy lỗi? | Tách dấu tiền và lỗi, tính tổng trên ID giao dịch gốc |
| 13–14 | Lỗi PIN tập trung ở đâu, có lặp trên cùng thẻ không? | So cả số lượt và tỷ lệ theo kênh. Phân tích thêm theo thời gian trước khi kết luận về nguyên nhân |

## 2. Khách đã mở thẻ nhưng không giao dịch có thật sự tồn tại?

**Có 5.250 mã thẻ không thấy trong log. Chưa biết có bao nhiêu thẻ chưa từng được sử dụng.** Tất cả 6.146 thẻ đều có tháng mở tài khoản cách ngày chốt hơn 2 năm. Do đó tiêu chí tuổi tài khoản của Q9 không giúp thu hẹp nhóm trong bản này. Tháng mở tài khoản cũng có thể khác tháng phát hành mã thẻ hiện tại.

Truy vấn 08 bắt đầu từ danh mục thẻ, ghép trái với lịch sử theo thẻ và danh sách khách có log. Với thẻ đã phát sinh, dùng lần chi dương không ghi lỗi gần nhất để kiểm tra cửa sổ 02–31/10/2024. Mốc 30 ngày chỉ là cách khảo sát, chưa phải định nghĩa thẻ ngủ đông.

| Nhóm loại trừ lẫn nhau ở cấp thẻ | Số thẻ | Số chủ thẻ trong nhóm | Cách đọc |
|---|---:|---:|---|
| A · Chủ thẻ hoàn toàn không có log | 5.006 | 1.697 | Kiểm tra độ bao phủ trước. Không suy ra khách đã rời bỏ |
| B · Thẻ không có log nhưng chủ có giao dịch bằng thẻ khác | 244 | 172 | Ưu tiên kiểm lịch sử thay thế và hiệu lực. 239 thẻ có tháng hết hạn trước 10/2024 |
| C · Chỉ có giao dịch lỗi | 0 | 0 | Vẫn giữ điều kiện để phát hiện ở lần cập nhật sau |
| D · Có lượt không ghi lỗi nhưng không có chi dương không lỗi | 0 | 0 | Có thể gặp khi chỉ có hoàn tiền hoặc lượt bằng 0 |
| E · Từng chi nhưng không chi trong 30 ngày cuối | 109 | 90 | Toàn bộ 109 thẻ có tháng hết hạn trước 10/2024. Kiểm tra chuyển sang thẻ khác trước khi xem là giảm sử dụng |
| F · Có chi trong 30 ngày cuối | 787 | 300 | Trong đó 746 thẻ có tháng hết hạn ghi nhận trước 10/2024. Cần xác minh độ tin cậy của hạn thẻ |

Tổng A–F bằng 6.146 thẻ. Một người có thể sở hữu nhiều thẻ ở nhiều nhóm nên không cộng cột chủ thẻ. Trong 303 khách có log, 300 khách có chi dương không ghi lỗi trong 30 ngày cuối. Đây là lý do cần kiểm tra riêng cấp khách và cấp thẻ khi xây dựng chiến dịch giữ chân.

**Điều cần hỏi chủ nguồn** là vì sao toàn bộ khách có giao dịch nằm trong dải ID 0–499, lịch sử có đủ từ ngày mở hay không và hệ thống có cấp lại thẻ theo mã mới không. Nếu chưa có xác nhận, chỉ sử dụng các nhóm trên để khảo sát. Không lập danh sách đóng thẻ.

## 3. Quyết định làm sạch thay đổi chỉ tiêu bao nhiêu?

Quy ước tạm thời là khoản dương không ghi lỗi được tính vào chi gộp quan sát. Khoản âm không ghi lỗi được coi là hoàn theo mô tả. Đơn vị trình bày theo tệp, chờ xác nhận tiền tệ. Không có trạng thái quyết toán riêng.

| Cách tính trên cùng 157.224 lượt | Số tiền | Hệ quả |
|---|---:|---|
| Cộng mọi khoản dương | 7.709.827,49 | Gồm 2.627 lượt có lỗi, làm tăng 175.939,94 tương đương 2,34% so với quy ước chi gộp |
| Chi dương không ghi lỗi | 7.533.887,55 | 146.292 lượt. Dùng để đối chiếu cơ cấu chi |
| Chi ròng quan sát | 6.706.704,55 | Đã trừ 827.183,00 từ 8.075 lượt âm không ghi lỗi |
| Chi gộp nếu loại giao dịch sau tháng hết hạn | 2.395.916,92 | Mất 5.137.970,63 tương đương 68,20% chi gộp. Chưa có căn cứ để loại |

Truy vấn 09 phát hiện **106.870 lượt trên 854 thẻ** sau tháng hết hạn. Cần xác nhận phiên bản thẻ, khả năng gia hạn và cách ghi tháng/năm. Giữ dòng gốc và cờ bất nhất cho đến khi có bằng chứng. Truy vấn 10 còn phát hiện 121 dòng số tiền bằng 0, trong đó 2 lượt có lỗi. Giữ chúng trong phân tích lượt, tách khỏi chi tiêu và kiểm tra mục đích ghi nhận.

## 4. Lỗi giao dịch là dữ liệu phục vụ phân tích

- **2.738/157.224 lượt có lỗi (1,741%)**. Tách mã cho ra 2.756 cặp giao dịch–mã lỗi vì 18 lượt có hai mã. Không tính tỷ lệ lỗi chung bằng tổng số cặp.
- Ba mã xuất hiện nhiều nhất là Insufficient Balance (1.773), Bad PIN (395) và Technical Glitch (329). Không quy tất cả cho lỗi kỹ thuật.
- **395 lượt Bad PIN liên quan 198 khách và 260 thẻ.** Trong đó 98 thẻ có ít nhất hai lượt trong cả kỳ. Chưa biết các lỗi đó có liên tiếp hay không.

| Kênh | Lượt Bad PIN | Tất cả lượt của kênh | Tỷ lệ trên lượt của kênh |
|---|---:|---:|---:|
| Chip | 293 | 112.114 | 0,261% |
| Swipe | 102 | 27.327 | 0,373% |
| Online | 0 | 17.783 | 0% |

Chip có nhiều lượt Bad PIN nhất, trong khi Swipe có tỷ lệ cao hơn trên toàn bộ lượt của kênh. Chưa có cờ yêu cầu nhập PIN. Cần kiểm tra cơ cấu merchant, loại thẻ, tỷ lệ giao dịch có yêu cầu PIN và mức độ ổn định theo tháng trước khi chọn nơi thử nghiệm. Không kết luận Swipe gây ra lỗi.

## 5. Nhật ký quyết định xử lý đề xuất

| Quan sát | Cách xử lý | Kiểm tra lại sau xử lý |
|---|---|---|
| Bốn bảng không phát hiện khóa chính thiếu hoặc trùng. Khóa ngoại và chủ thẻ khớp | Giữ nguyên, lưu kiểm tra 01–02 để chạy lại | Đếm 2.000 hồ sơ, 6.146 thẻ, 157.224 lượt, 109 MCC. Ghép bảng không nhân lượt hay tiền |
| `num_credit_cards` khớp tổng số thẻ ở 2.000/2.000 hồ sơ, khớp số thẻ Credit ở 201 hồ sơ | Dùng `num_credit_cards` làm tổng số thẻ mọi loại. Tính số Credit riêng từ mã thẻ và loại thẻ. Giữ cột nguồn để truy vết | So theo từng chủ thẻ, tách Prepaid |
| Có 26 thẻ Credit ghi hạn mức 0 | Gắn cờ, xác minh ngày hiệu lực và lý do ghi 0. Tính mẫu số mỗi thẻ một lần | Nếu tổng hạn mức khách bằng 0 hoặc không xác định, tỷ số để trống kèm lý do. Không tự điền trung bình |
| Trường kênh có ba nhóm. Thiếu bang ở 17.921 lượt, 138 dòng ghi Chip với thành phố ONLINE | Giữ kênh gốc và cờ địa lý mâu thuẫn. Tách online, quốc gia, bang Mỹ, chưa rõ | Báo số dòng ngoài phạm vi trước Q10 và bản đồ. Không điền bang theo nơi ở khách |
| Ngày và số tiền giao dịch đọc được. Ngày thẻ chỉ có tháng, mã lỗi có thể chứa dấu phẩy | Chuẩn hóa kiểu trong SQL, giữ độ chi tiết tháng, giữ nguyên chuỗi lỗi gốc. Tách mã trong truy vấn riêng | Đối chiếu truy vấn 08–12. Giữ tổng giao dịch lúc phân tích lỗi |

## 6. Kết quả cần có trước khi dùng dữ liệu trên dashboard

1. Lưu quy tắc cho từng cột, lý do thay đổi, số dòng ảnh hưởng và cách khôi phục từ nguồn. Phân biệt kiểm tra đạt, cần chuẩn hóa, gắn cờ và chờ xác minh.
2. Đối soát số khách, số thẻ, số lượt, tổng tiền từng dấu và số lượt lỗi theo tháng, theo nhóm và toàn kỳ. Chênh lệch do bộ lọc nghiệp vụ phải giải thích được.
3. Kiểm riêng thẻ thiếu log, thẻ nhiều lỗi, khách nhiều thẻ, thẻ có hạn mức 0 và lượt sau hạn. Chạy lại thử trên cùng nguồn để xác nhận kết quả ổn định.
4. Cho phép dùng các chỉ tiêu đạt kiểm tra. Giữ riêng các kết luận về chưa từng dùng thẻ, dư nợ, quá hạn hoặc gian lận cho tới khi đủ bằng chứng.

**Nếu một trường đã sạch**, giữ nguyên và ghi phép kiểm tra đã đạt. Năng lực phân tích thể hiện ở việc giải thích vì sao giữ hoặc đổi dữ liệu, đo ảnh hưởng tới quyết định và cho phép người khác kiểm tra lại.
