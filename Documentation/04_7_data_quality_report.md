# Aurora Bank | Data Quality Report

**Bước 04.7 · Bản 1.0 · Chốt phạm vi 01/01/2022–31/10/2024**

**Kết luận — Đủ điều kiện bắt đầu bước 05 có kiểm soát.** Giữ nguyên bốn bảng nguồn. Có thể chuẩn hóa kiểu, tạo cờ và kiểm tra đối soát. Tạm giữ các kết luận về đóng thẻ, rời bỏ, nợ quá hạn, tăng hạn mức và gian lận đã xác nhận cho đến khi có bằng chứng bổ sung.

Báo cáo tổng hợp kết quả kiểm nhập 17/17 do người thực hiện cung cấp, profiling CSV gốc và các phép thử PostgreSQL 18 riêng của bước 04. Các số dưới đây là mốc **trước xử lý**. Chưa nghiệm thu dữ liệu sau làm sạch và chưa truy vấn lại database chính trong lần tổng hợp này.

## 1. Phạm vi và mức ảnh hưởng

| Bảng | Một dòng đại diện cho | Số dòng = số khóa duy nhất | Đánh giá |
|---|---|---:|---|
| users_data | Một hồ sơ theo id | 2.000 | Đủ khóa, cần chuẩn hóa tiền và tọa độ |
| cards_data | Một mã thẻ theo id | 6.146 | Khớp chủ, hạn thẻ và hạn mức cần xác minh |
| transactions_data | Một lượt thử theo id | 157.224 | Đủ 34 tháng, phạm vi khách hạn chế |
| mcc_codes | Một mã ngành theo mcc_id | 109 | Đủ mã, có mô tả dùng chung |

- **P1 · Cao** — Có thể đảo ngược quyết định hoặc làm sai KPI chính. Phải kiểm soát trước khi dùng chỉ tiêu liên quan. Nếu thiếu nguồn, chỉ công bố phần đo được kèm giới hạn.
- **P2 · Trung bình** — Ảnh hưởng một nhóm hoặc phép tính. Chuẩn hóa, gắn cờ và đối chiếu trước khi sử dụng.
- **P3 · Theo dõi** — Giá trị có thể hợp lệ. Giữ nguyên và kiểm tra khi làm mới.

Mức ưu tiên phản ánh hậu quả nghiệp vụ. Một dòng có thể thuộc nhiều vấn đề. Không cộng các số dòng bên dưới để tính tỷ lệ dữ liệu lỗi chung.

## 2. Sổ vấn đề và quy tắc xử lý

### 2.1. Hồ sơ khách hàng · [Bằng chứng U01–U16](04_1_users_data_profiling.md)

| Mã | Bằng chứng và ảnh hưởng | Xử lý bước 05 và điều kiện đạt |
|---|---|---|
| U01 · P3 | Không thiếu ở 14 trường. Có ID 0 và hai hồ sơ chung địa chỉ chuẩn hóa. Xóa trùng theo địa chỉ sẽ mất khách | Giữ cả hai, dùng id làm khóa. Đủ 2.000 ID từ 0–1.999 |
| U02 · P2 | Tuổi 18–101, thiếu mốc tính tuổi. 302 người đạt tuổi nghỉ hưu khai báo | Giữ current_age đúng nguồn ở 2.000 dòng, không thêm tuổi quy đổi hay suy ra đã nghỉ hưu |
| U03 · P2 | Ba trường tiền chứa ký hiệu $. Thu nhập năm thấp nhất 1. Theo IQR có 15 thu nhập thấp, 103 cao và 51 mức nợ cao. Trung bình và tỷ số dễ bị kéo lệch | Kiểm mẫu rồi bỏ ký hiệu và chuyển NUMERIC cho per_capita_income, yearly_income, total_debt. Đủ 2.000 số mỗi trường, giữ 15 giá trị thu nhập đầu người bằng 0 và 102 khoản nợ bằng 0. So trung vị, không cắt ngoại lệ |
| U04 · P1 | Chỉ có tổng dư nợ và thu nhập năm. Không đủ nghĩa vụ trả nợ tháng, lịch sử thu nhập, tất toán hay quá hạn | Tính debt_to_annual_income bằng tổng nợ chia thu nhập năm dương, còn lại NULL. Hiển thị % một lần. Không áp ngưỡng DTI 40% hay gán nợ xấu. Nợ 0 chưa chứng minh đã tất toán |
| U05 · P2 | 45 vĩ độ dạng ngày, chiếm 2,25%. Ép kiểu trực tiếp có thể thất bại | Kiểm từng trục trước khi ép kiểu, vĩ độ ±90, kinh độ ±180. Đặt NULL riêng trường số sai, giữ nguồn. Đạt 1.955 vĩ độ, 2.000 kinh độ và 1.955 cặp hợp lệ. Đây là nơi ở |
| U06 · P1 | num_credit_cards khớp mọi loại thẻ ở 2.000 khách nhưng chỉ khớp riêng Credit ở 201 khách | Diễn giải là tổng thẻ. Tính số Credit từ cards_data. Tổng 6.146 thẻ, 1.313 người sở hữu Credit và 687 người không sở hữu |
| U07 · P3 | Điểm 480–850, không thiếu. Sai biên làm lệch phân khúc | Poor 300–579 có 81, Fair 580–669 có 348, Good 670–739 có 931, Very Good 740–799 có 474, Excellent 800–850 có 166. Tổng 2.000, mỗi khách đúng một nhóm |

### 2.2. Danh mục thẻ · [Bằng chứng C01–C15](04_2_cards_data_profiling.md)

| Mã | Bằng chứng và ảnh hưởng | Xử lý bước 05 và điều kiện đạt |
|---|---|---|
| C01 · P2 | 9.238 lần phát hành dễ bị đếm thành số thẻ. Không thấy số thẻ thiếu hay trùng | Đếm id, giữ num_cards_issued riêng. Giữ Debit 3.511, Credit 2.057, Debit (Prepaid) 578. Mastercard 3.209, Visa 2.326, Amex 402, Discover 209 |
| C02 · P1 | Hạn mức dạng chuỗi. 31 thẻ bằng 0, gồm 26 Credit của 25 khách. 12 khách tổng hạn mức Credit bằng 0. Ba thẻ Credit hạn mức 0 có 432 lượt | Chuyển NUMERIC, giữ 0. Q8 cộng riêng hạn mức mỗi thẻ Credit đúng một lần theo khách rồi ghép tổng chi Credit. Mẫu 0 hoặc chưa biết trả NULL. Giữ 354 lượt dương không lỗi, 68 âm không lỗi và 10 lỗi trong 432 lượt |
| C03 · P1 | 5.902 thẻ có hạn trước 10/2024. 106.870 lượt trên 854 thẻ sau tháng hết hạn, 0 trước tháng mở. Loại bỏ sẽ mất khoảng 68% lượt | Đọc Mon-YY về đầu tháng, so theo tháng. Gắn cờ khi tháng giao dịch lớn hơn tháng hết hạn. Giữ mọi lượt, báo độ nhạy khi tách nhóm. Xin lịch sử tái phát hành và mốc cập nhật |
| C04 · P2 | 248 thẻ mở và hết hạn cùng tháng. 268 thẻ có năm đổi PIN sau năm hết hạn | Giữ hai cờ riêng, giữ độ chính xác tháng hoặc năm. Không tự sửa hạn hoặc suy ra nguyên nhân lỗi PIN |
| C05 · P3 | 5.500 thẻ có chip, 646 không có. Không thấy lượt Chip trên thẻ không chip | Giữ has_chip là thuộc tính thẻ, kiểm lại 0 vi phạm sau ghép. Phân biệt với kênh từng lượt |

### 2.3. Nhật ký giao dịch · [SQL kiểm tra 1–4](../SQL/02_data_profiling/05_quick_checks.sql)

| Mã | Bằng chứng và ảnh hưởng | Xử lý bước 05 và điều kiện đạt |
|---|---|---|
| T01 · P2 | Thời gian TEXT kiểu tháng/ngày/năm, 0 lỗi định dạng. Chưa biết múi giờ | Dùng mẫu MM/DD/YY HH24:MI, tạo timestamp giữ giờ nguồn. Kiểm 157.224 giá trị, đủ 34 tháng, ngày đầu 01/01/2022 và cuối 31/10/2024. Không tự đổi múi giờ |
| T02 · P1 | 2.738 lượt lỗi, 8.184 âm, 121 bằng 0. Các tập giao nhau | Tách trạng thái lỗi và dấu tiền thành hai trường. TRIM ô lỗi, trống là không ghi lỗi. Giữ tất cả lượt. Chỉ tính chi dương và hoàn âm khi không ghi lỗi. Đối chiếu mục 3 |
| T03 · P1 | 18 lượt đa lỗi. Tách rồi cộng tiền gây nhân bản | Tạo bảng phụ theo id giao dịch và mã lỗi đã tách dấu phẩy, bỏ khoảng trắng. Đạt 2.756 cặp trên 2.738 ID. Tính tiền trên bảng lượt. Tỷ lệ lỗi chung 1,74% |
| T04 · P2 | use_chip có ba kênh dù dictionary mô tả cờ. 395 lượt Bad PIN trên 260 thẻ của 198 khách | Đổi tên phân tích thành transaction_method. Chip 112.114 lượt có 293 Bad PIN, Swipe 27.327 có 102, Online 17.783 có 0. Mẫu số theo kênh vì chưa biết lượt yêu cầu PIN |
| T05 · P1 | Thiếu state 17.921 và ZIP 19.106. Toàn bộ 17.783 Online thiếu cả hai. Có 138 Chip ghi thành phố ONLINE. State lẫn quốc gia | Giữ ZIP dạng chữ và NULL. Gắn cờ bất nhất, tách bang Mỹ, DC, quốc gia, trực tuyến và chưa rõ. Q10 chỉ đếm bang xác định theo quy ước, báo số loại khỏi phép đo. Không điền địa chỉ nhà hoặc suy ra GPS |
| T06 · P1 | Không có kết quả quyết toán hoặc nhãn gian lận | Gọi đúng là không ghi lỗi. Dùng đa bang, chuỗi lỗi và vượt P95 để sàng lọc. Không coi cảnh báo là gian lận đã xác nhận hoặc chi tiêu là doanh thu ngân hàng |

### 2.4. Danh mục ngành · [SQL kiểm tra 5–6](../SQL/02_data_profiling/05_quick_checks.sql)

| Mã | Bằng chứng và ảnh hưởng | Xử lý bước 05 và điều kiện đạt |
|---|---|---|
| M01 · P2 | 109 mã, 108 mô tả, không thiếu. 3722 và 4112 cùng ghi Passenger Railways, lần lượt 214 và 27 lượt | Giữ mã TEXT, ghép theo mcc_id. Hiển thị mã kèm mô tả. Tính P95 riêng từng mã. Đề nghị chủ danh mục xác nhận trước khi sửa tên |
| M02 · P1 | 4829 Money Transfer đóng góp 575.740,00 trong giá trị dương không lỗi. Có thể làm lệch phân tích mua sắm | Giữ trong tổng, thêm cờ chuyển tiền. Kịch bản loại riêng 4829 còn 6.958.147,55. Rà các mã tài chính khác trước khi gọi là tổng mua sắm |

### 2.5. Quan hệ và độ bao phủ · [SQL A–M](../SQL/02_data_profiling/06_q9_q12.sql) · [Giải thích Q9 và Q12](04_6_phan_tich_yeu_cau_va_giu_chan.md)

| Mã | Bằng chứng và ảnh hưởng | Xử lý bước 05 và điều kiện đạt |
|---|---|---|
| X01 · P1 | 303/2.000 khách có log. Không có log cho 1.500 ID từ 500 trở lên, 236 hồ sơ sinh từ 1997. Top 10% thu nhập có log ở 23/200. Mô tả nêu khoảng 1,3 triệu lượt | Giữ đủ hồ sơ bằng LEFT JOIN với bảng đã gộp theo khách. Tạo cờ có lịch sử, tách 1.697 người chưa quan sát khỏi người chi 0. Không suy rộng hành vi Gen Z hay toàn danh mục |
| X02 · P1 | Cả 6.146 tài khoản thẻ mở trước kỳ log. 5.250 thẻ vắng log gồm 5.006 thẻ của chủ cũng vắng và 244 thẻ của 172 chủ có log | Q9 chỉ lập nhóm rà soát, chưa kết luận chưa từng dùng. Xin lịch sử từ lúc mở, trạng thái kích hoạt và khóa thẻ cũ–mới trước khi xét đóng |
| X03 · P1 | 02–31/10/2024 có 790 thẻ có log, 787 có chi. 109 thẻ từng chi nay vắng chi thuộc 90 chủ, 87 chủ vẫn chi bằng thẻ khác | Tách lần cuối có log và lần cuối có chi theo thẻ và khách. Q12 dùng khoảng giữa hai lượt >720 giờ, được 14 khách. Đo riêng 3 khách đang vắng ít nhất 30 ngày. Không gán đã rời bỏ |
| X04 · P1 | Khóa hiện khớp. Ghép theo chủ đơn thuần có thể nhân số lượt, tiền và hạn mức | Ghép giao dịch với thẻ qua card_id và client_id, với khách qua client_id, với MCC qua mcc. Đạt 0 thiếu khách, 0 sai chủ, 0 thiếu MCC. Kiểm tổng và từng nhóm tháng × loại thẻ × MCC |
| X05 · P1 | Dữ liệu gốc chứa số thẻ, CVV, địa chỉ và tọa độ nhà | Chỉ chọn cột cần thiết trong lớp phân tích. Loại trường nhạy cảm khỏi Power BI, ẩn danh nhóm nhỏ và không công bố ID gốc. Kiểm cả drill-through và dữ liệu xuất |

## 3. Mốc nghiệm thu tiền và lỗi

| Trạng thái | Dương | Âm | Bằng 0 | Tổng lượt | Tổng tiền có dấu |
|---|---:|---:|---:|---:|---:|
| Không ghi lỗi | 146.292 | 8.075 | 119 | 154.486 | 6.706.704,55 |
| Có lỗi | 2.627 | 109 | 2 | 2.738 | 167.778,94 |
| Tổng | 148.919 | 8.184 | 121 | 157.224 | 6.874.483,49 |

- Chi dương 7.533.887,55 trừ hoàn 827.183,00 bằng chi ròng 6.706.704,55. Tiền lỗi dương 175.939,94 cộng lỗi âm −8.161,00 bằng 167.778,94.
- Mã lỗi gồm Insufficient Balance 1.773, Bad PIN 395, Technical Glitch 329, Bad Card Number 97, Bad Expiration 74, Bad CVV 71 và Bad Zipcode 17.
- Q8 trong 30 ngày cuối có 14 lượt chi trên thẻ Credit hạn mức 0. Tám lượt thuộc khách tổng hạn mức 0, sáu lượt thuộc khách tổng dương. Không loại tiền chi khi tỷ lệ không tính được.

## 4. Bàn giao sang bước 05

| Thứ tự | Việc cần làm | Điều kiện hoàn tất |
|---|---|---|
| 05.1 | Analyst lưu kết quả kiểm tra nguồn bằng [SQL nhập liệu](../SQL/01_database_setup/02_validate_import.sql) và [SQL cơ bản](../SQL/02_data_profiling/05_quick_checks.sql) | Đúng aurora_bank, đối chiếu các mốc với cùng phiên bản nguồn |
| 05.2 | Tạo view trong public cho hồ sơ, thẻ và MCC. Dùng [bản xem thử hồ sơ](../SQL/02_data_profiling/03_users_preview.sql) | Đạt U01–U07, C01–C05, M01. Không cập nhật bảng gốc |
| 05.3 | Tạo view một dòng mỗi lượt, bảng lỗi riêng và các cờ | Đạt T01–T06, M02 và toàn bộ mục 3. Không nhân tiền |
| 05.4 | Gộp riêng theo khách và thẻ, tính chỉ số phụ thuộc ngày chốt sau khi lọc kỳ phù hợp | Đạt X01–X05. Giữ lịch sử trước kỳ khi đo khoảng nghỉ. Đối soát chi tiết và tổng |
| 05.5 | Chạy lại trên cùng đầu vào, ghi kỳ, giá trị kỳ vọng, thực tế, chênh lệch và kết quả | Không lệch số dòng, khóa hoặc tiền đến cent. Không phát sinh NULL ngoài quy tắc. Chạy lại cho cùng kết quả |

**Nếu lệch**, dừng chỉ tiêu liên quan, xác định bước đầu tiên phát sinh chênh lệch, kiểm tra khóa và bộ lọc, sửa quy tắc rồi chạy lại. Khi đổi bản nguồn, lưu mốc mới riêng sau khi giải thích biến động.

**Việc còn mở.** Đội dữ liệu xác nhận cách trích xuất, múi giờ, đồng tiền và trạng thái giao dịch. Đội thẻ xác nhận hạn, tái phát hành và hạn mức dùng chung. Đội tín dụng cung cấp lịch sử thu nhập, nghĩa vụ trả nợ, sao kê và tất toán. Đội vận hành xác nhận danh mục MCC, thiết bị, lượt yêu cầu PIN và kết quả điều tra. Các xác nhận này chỉ chặn kết luận phụ thuộc tương ứng.

**Trạng thái bàn giao** · Đã tổng hợp và chốt quy tắc bước 04. Chưa thực hiện các phép biến đổi hoặc nghiệm thu bước 05.
