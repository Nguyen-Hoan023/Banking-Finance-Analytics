# Aurora Bank | Hoàn tất thẻ, MCC và đối soát bốn bảng

Người thực hiện xác nhận đã lưu users_data và transactions_data. Bản kiểm thử dùng PostgreSQL 18 tạm, giả lập thời gian đã đổi thành transaction_datetime kiểu timestamp và giữ errors gốc. Cần xác nhận tên trường thực tế trước khi chạy. Chưa xác nhận kết quả tại database chính.

## 1. Kiểm tra trạng thái trong tab mới

Mở [05_check_four_tables.sql](../SQL/03_data_cleaning/05_check_four_tables.sql), chọn riêng A rồi B và nhấn F5. A xem đúng aurora_bank và kiểu cột, B kiểm dòng và khóa. Nếu kết quả khác các trạng thái dưới đây, xem cột nào đã có trước khi thay đổi. Không chạy lại nguyên khối ALTER trên bảng đã đổi một phần.

| Bảng | Dòng và ID | Trạng thái dự kiến |
|---|---:|---|
| users_data | 2.000 | 16 cột, tỷ số nợ năm và nhóm điểm |
| cards_data | 6.146 | 12 cột trước, 15 sau. Hạn mức numeric, hai trường ngày date và 3 cờ |
| transactions_data | 157.224 | Kiểm tên và kiểu thời gian, cột lỗi, khóa, amount có dấu. Không suy ra đã làm sạch từ số cột |
| mcc_codes | 109 | 2 cột trước, 4 sau. Mã vẫn là text |

## 2. Thẻ

Nếu ba trường nguồn còn TEXT và chưa có cờ, dùng [03_cards_in_place.sql](../SQL/03_data_cleaning/03_cards_in_place.sql) theo [hướng dẫn thẻ](05_2b_cards_in_place.md). Chọn từng khối 1–7 và 8b. Nếu đã có đủ kiểu và cờ chỉ kiểm 5–7, 8b. Câu 8 cũ chỉ dùng khi date là TEXT gốc và còn use_chip. Nếu đã chuyển ngày thì dùng E của file đối soát thay thế. Không để phiên giữ khóa trong lúc đọc tài liệu.

Kiểm 6.146 thẻ, 2.000 chủ, 9.238 lần phát hành, tổng hạn mức mọi loại 88.179.698. Có 31 hạn mức 0, 248 thẻ mở và hết hạn cùng tháng, 268 năm đổi PIN sau năm hết hạn. Trong 1.313 chủ Credit, 12 có tổng hạn mức 0 và 13 có cả hai mức. Không xóa thẻ. Đối chiếu 0 khách lệch số thẻ. Nếu vừa sửa và mọi kiểm tra khớp, chạy riêng COMMIT trong tab thẻ. Nếu lỗi, ROLLBACK ngay.

## 3. MCC

Mở [04_mcc_in_place.sql](../SQL/03_data_cleaning/04_mcc_in_place.sql) ở tab mới. Bôi đen từng khối đánh số rồi F5.

1. Kiểm số dòng, mã, tên và định dạng. Mong đợi 109, 109, 108, 0, 0, 0. Hai mã cùng tên vẫn có khóa khác nhau.
2. Chọn từ BEGIN đến hết $check$. Kiểm đúng nguồn, số lượng và định dạng. Nếu có lỗi, chạy ROLLBACK.
3. TRIM chỉ bỏ khoảng trắng hai đầu. UPDATE 0 là đúng. Toán tử || ghép mã với tên cho nhãn Power BI. Cờ chuyển tiền chỉ đánh dấu 4829 theo danh mục hiện tại. Hai cột STORED tự cập nhật khi nguồn thay đổi.
4. Xác nhận 109 dòng, 109 nhãn, 108 mô tả, một mã chuyển tiền.
5. Xác nhận 3722 và 4112 vẫn là Passenger Railways, hai nhãn riêng và cờ false. 4829 là Money Transfer, cờ true. Chờ chủ danh mục xác minh, không tự sửa ngành.
6. Chỉ chọn một lệnh. Nếu đúng chạy riêng COMMIT trong tab MCC, nếu sai chạy ROLLBACK. Chạy cả file sẽ tự hoàn tác. Nếu đã có cả hai cột chỉ chạy 1, 4 và 5.

## 4. Kiểm tra sau lưu

Trong tab mới chạy A–E của file đối soát lần lượt. A và B như mục 1. C kiểm bằng LEFT JOIN, D chỉ dùng đúng định nghĩa trạng thái lỗi, E so theo tháng. Đọc ghi chú trong file để chọn cột phù hợp.

| Câu | Mốc kỳ vọng | Nếu lệch |
|---|---|---|
| C | 157.224 dòng và ID, 0 thiếu khách/thẻ đúng chủ/MCC. 432 lượt Credit hạn mức 0. MCC 3722 và 4112 có 214 và 27 lượt. Tổng có dấu 6.874.483,49 | So từng phép nối. Kiểm tra còn đủ lượt lỗi và hoàn |
| D | 154.486 lượt không ghi lỗi. Chi 7.533.887,55, hoàn −827.183,00, ròng 6.706.704,55. Chuyển tiền dương 575.740,00. Chi trừ riêng 4829 còn 6.958.147,55 | Kiểm trạng thái, dấu và mã. Không coi toàn bộ phần còn lại là mua sắm |
| E | 157.224 lượt, 0 thiếu ngày, 0 trước mở, 106.870 sau tháng hết hạn trên 854 thẻ | Kiểm ngày tháng, năm hai chữ số và mốc đầu tháng. Giữ lượt sau hạn để xác minh |

Các mốc trên dùng cho bản CSV 01/2022–10/2024. Lưu kết quả thực tế trước khi chuyển sang tính chỉ số hành vi. Chưa kết luận đã hoàn thành toàn bộ bước 05 chỉ từ số cột và trạng thái COMMIT.
