# Aurora Bank | Xác định bài toán kinh doanh

**Giai đoạn 01 · Bản nháp cập nhật theo yêu cầu storytelling · 18/12/2026**

## 1. Ban lãnh đạo cần quyết định điều gì?

Khi duyệt báo cáo, Ban lãnh đạo Aurora Bank cần chọn **nhóm khách hàng đáng thử nghiệm chăm sóc, điểm phát sinh lỗi cần ưu tiên xử lý và giao dịch cần rà soát thêm**. Phân tích dựa trên danh mục khách hàng, thẻ và lịch sử giao dịch quan sát từ 01/01/2022 đến 31/10/2024. Chưa có hạn bàn giao được xác nhận.

Đề bài đặt mục tiêu tăng chi tiêu thẻ đồng thời kiểm soát rủi ro nợ xấu. Trong phạm vi bốn bảng, có thể đo hoạt động dùng thẻ, lỗi ghi nhận và dấu hiệu bất thường. Muốn đánh giá doanh thu, lợi nhuận, nợ xấu hay hiệu quả sau can thiệp cần thêm dữ liệu. Các nhận định như “nhiều thẻ không hoạt động” và “khách chi nhiều dễ vỡ nợ” trong bối cảnh đề bài cần được kiểm tra trước khi dùng làm căn cứ hành động.

**Ưu tiên đề xuất** là tìm cơ hội tăng mức sử dụng thẻ và cải thiện chất lượng giao dịch. Thực hiện song song việc rà soát tín hiệu bất thường. Tạm hoãn kết luận về cấp hạn mức, đóng thẻ và tình trạng nợ của từng khách.

## 2. Từ câu hỏi kinh doanh đến bằng chứng

S1–S10 theo thứ tự trong đề Word. Q là số câu trong tệp mô tả. Cột cuối cho biết khi nào cần thay đổi cách diễn giải hoặc quyết định.

| Người sử dụng và quyết định | Câu hỏi cần giải đáp | Bằng chứng cần xem | Điều có thể làm thay đổi quyết định |
|---|---|---|---|
| Marketing · S1, S5 · chọn nhóm thử VIP Care | Khách thu nhập cao có chi tiêu đều không? Bao nhiêu người đủ lịch sử để đánh giá? | Top 10% thu nhập trong hồ sơ, số tháng có chi, chi mỗi khách, khoảng nghỉ. Đối chiếu Q6, Q11, Q12 | Nếu phần lớn nhóm thiếu lịch sử, ưu tiên bổ sung dữ liệu. Thu nhập cao chưa chứng minh tài sản ròng cao |
| Đội thẻ · S3 · khuyến khích dùng Credit | Người có điểm tốt, sở hữu Credit có ít dùng sản phẩm này dù vẫn chi bằng Debit không? | Số chủ thẻ, lượt chi mỗi khách–tháng và tỷ trọng chi Credit, tách Prepaid. Đối chiếu Q8, Q14 | Nếu chênh lệch do số thẻ sở hữu hoặc thời gian quan sát, xem lại phân khúc. Ít dùng Credit chưa chứng minh thiếu hạn mức |
| Marketing và đối tác · S2, S4 · chọn ngành hàng, địa bàn | Tổng chi tăng do thêm khách, thêm lượt hay tăng giá trị mỗi lượt? MCC và địa bàn nào đóng góp nhiều? | Tổng chi gộp, chi ròng, khách có chi, lượt mỗi khách, giá trị mỗi lượt theo tháng, MCC, bang merchant. Q4 bổ sung cơ cấu thương hiệu thẻ | Nếu xếp hạng phụ thuộc vài khách lớn hoặc thay đổi khi tách hoàn tiền và chuyển tiền, thu hẹp khuyến nghị |
| Vận hành · S2, S8 · ưu tiên xử lý lỗi PIN | Kênh, nhóm thẻ hoặc merchant nào vừa ảnh hưởng nhiều khách vừa có tỷ lệ lỗi cao kéo dài? | Số khách gặp Bad PIN, số lượt, tỷ lệ trên lượt đủ điều kiện, xu hướng theo tháng và so sánh cùng kênh | Nếu khác biệt mất đi khi so cùng kênh, kiểm tra cơ cấu giao dịch. Cần log xử lý để xác định nguyên nhân kỹ thuật |
| Đội điều tra · S7 · chọn trường hợp cần kiểm tra | Có bao nhiêu khách giao dịch ở ít nhất 3 bang trong ngày hoặc có giao dịch vượt P95 của MCC? | Q10 ở cấp khách–ngày, Q13 ở cấp giao dịch. So lại theo từng thẻ, kênh và lịch sử trước đó | Nếu nhiều bang đến từ nhiều thẻ hoặc dữ liệu online, hạ ưu tiên. Thiếu nhãn điều tra để đánh giá tỷ lệ phát hiện đúng |
| Tín dụng · S6, S9, S10 · đánh giá khả năng xem xét hạn mức | Đo được gánh nặng nợ, quá hạn, tăng thu nhập và tất toán tới đâu? | Phân bố điểm, Q8 và Q14 mô tả chi tiêu. Cần bổ sung nghĩa vụ nợ tháng, sao kê, hạn mức hiệu lực, lịch sử thanh toán và thu nhập | Chưa đủ bằng chứng để áp ngưỡng DTI 40%, kết luận quá hạn hoặc đề xuất tăng hạn mức cá nhân |

## 3. Dữ liệu đại diện cho ai?

**Độ bao phủ là vấn đề phải giải quyết đầu tiên.** Tài liệu mô tả khoảng 1,3 triệu giao dịch. Tệp nhận được có 157.224 lượt của 303 khách và 896 thẻ. Toàn bộ 303 khách có giao dịch nằm trong dải ID 0–499, dù hồ sơ có 2.000 khách. Đây là dấu hiệu cần kiểm tra cách trích xuất. Chưa thể suy ra tại sao các khách khác vắng mặt.

| Câu hỏi | Tập dùng để trả lời | Điều cần tránh |
|---|---|---|
| Danh mục có bao nhiêu khách, thẻ, thương hiệu và nhóm điểm? | 2.000 hồ sơ khách và 6.146 mã thẻ tại thời điểm trích xuất chưa rõ | Dùng bộ lọc giao dịch làm mất khách hoặc thẻ không có log |
| Ai chi tiêu, chi ở đâu và gặp lỗi gì? | Các lượt trong tệp. Đếm lại khách và thẻ có quan sát trong từng kỳ, từng nhóm. Có 109 mã MCC | Dùng số khách có log cả kỳ làm mẫu số cố định cho mọi tháng hoặc suy rộng ra toàn ngân hàng |
| Ai ít dùng thẻ, chi ổn định hoặc có khoảng nghỉ dài? | Khách và thẻ đủ thời gian theo dõi cho câu hỏi tương ứng | Gán 1.697 khách hoặc 5.250 thẻ thiếu log thành không hoạt động. Gọi khoảng nghỉ là đã rời bỏ |

**Ví dụ về mẫu số.** 303/2.000 = 15,15% là tỷ lệ hồ sơ khách xuất hiện trong tệp giao dịch. Chưa thể gọi đây là tỷ lệ khách hàng hoạt động của Aurora Bank. Tương tự, không nên chọn top 10% thu nhập trong 303 người rồi gọi đó là top 10% toàn danh mục.

## 4. Khái niệm nào dễ làm sai kết quả?

| Điểm cần làm rõ | Bằng chứng từ tài liệu và dữ liệu | Cách làm đề xuất nếu chưa có xác nhận |
|---|---|---|
| Thế nào là sở hữu thẻ Credit? | Dictionary ghi `num_credit_cards` là số thẻ tín dụng. Trường này khớp số thẻ mọi loại của 2.000/2.000 khách, chỉ khớp số thẻ Credit của 201/2.000 khách | Dùng `num_credit_cards` làm tổng số thẻ mọi loại. Đếm mã thẻ Credit riêng biệt từ `cards_data` với `card_type = Credit`. Tách Debit và Debit (Prepaid) |
| Thế nào là chi tiêu và doanh thu? | Theo mô tả, số âm là hoàn tiền. Có 2.627 lượt mang số tiền dương nhưng có ghi lỗi. Thiếu phí, lãi và chi phí | Chi gộp quan sát = tổng tiền dương không ghi lỗi. Chi ròng trừ thêm trị tuyệt đối khoản hoàn không ghi lỗi. Chỉ dùng để mô tả mức chi qua thẻ |
| Ô lỗi trống có đồng nghĩa thành công? | Chưa có trạng thái quyết toán. Có 18 lượt chứa nhiều mã lỗi. `use_chip` thực tế có Chip, Swipe và Online | Dùng nhãn “không ghi lỗi”. Tỷ lệ lỗi chung = số ID có lỗi / tổng ID trong cùng phạm vi. Đếm riêng từng mã. Nếu chưa biết lượt nào yêu cầu PIN, ghi rõ mẫu thay thế và tách theo kênh |
| Hồ sơ và thẻ có cùng thời điểm với giao dịch? | 106.870 lượt phát sinh sau tháng hết hạn ghi trên thẻ. Năm sinh cộng tuổi cho ra 2019 hoặc 2020 | Xác minh lịch sử gia hạn, cấp lại và ngày chốt hồ sơ. Giữ cờ bất nhất. Giữ nguyên current_age theo hồ sơ. Hạn mức hiện có chỉ là giá trị ghi nhận |
| Có thể đo DTI và tỷ lệ sử dụng hạn mức không? | `total_debt` là tổng nợ. Thiếu nghĩa vụ trả nợ tháng theo công thức trong đề. Q8 yêu cầu chi Credit 30 ngày / tổng hạn mức | S6 dùng tổng nợ / thu nhập năm khi thu nhập dương, giữ nguyên ngoại lệ. Không áp ngưỡng DTI 40%. Với Q8, tính mỗi hạn mức một lần theo mã thẻ, để trống nếu mẫu bằng 0 hoặc chưa xác định. Không dùng Q8 để kết luận dư nợ hoặc vỡ nợ |
| Có thể so Gen Z và định vị giao dịch không? | Khách có log sinh muộn nhất năm 1995. Tọa độ thuộc nơi ở. Trường bang merchant chứa cả tên quốc gia và giá trị trống | Nếu lấy Gen Z từ 1997, ghi thiếu mẫu. Dùng tuổi gốc trong hồ sơ. Báo địa bàn merchant, tách online, không suy ra GPS khách |

## 5. Câu hỏi còn mở và người có thể trả lời

### Ưu tiên hỏi bên cung cấp dữ liệu

1. **157.224 dòng được chọn theo quy tắc nào?** Có lọc ID, thẻ, thời gian hay loại giao dịch không? Có giữ đủ mọi lượt của 303 khách suốt kỳ không? Nếu chỉ lấy một phần lượt, Q11–Q12 chỉ mô tả lịch sử thấy trong tệp. Nếu đủ lịch sử của nhóm được chọn, có thể đánh giá tính đều đặn trong nhóm đó sau khi kiểm tra thời gian theo dõi.
2. **Hồ sơ, hạn mức và hạn thẻ có hiệu lực khi nào?** Có bảng lịch sử thẻ cấp lại, hạn mức, sao kê, nghĩa vụ trả nợ và thanh toán không? Câu trả lời quyết định phạm vi Q8, S6, S9 và S10.
3. **Một dòng log thể hiện bước nào của giao dịch?** Cần xác nhận trạng thái duyệt hoặc quyết toán, quy tắc hoàn tiền, đơn vị tiền, múi giờ, lỗi và lượt có yêu cầu PIN. Các định nghĩa này ảnh hưởng tổng chi, tỷ lệ lỗi và cảnh báo theo ngày.

Nếu đây là toàn bộ dữ liệu được cấp cho dự án thực hành, ghi nhận các điểm chưa biết và tiếp tục theo phạm vi quan sát. Không yêu cầu người làm dự án tự đoán quy trình tạo dữ liệu.

### Chủ dự án duyệt các lựa chọn phân tích

- [ ] **Mục tiêu ưu tiên** — dùng tăng mức sử dụng thẻ và giảm lỗi làm hai quyết định chính. Phần rủi ro tập trung vào rà soát tín hiệu.
- [ ] **Kỳ so sánh** — đề xuất so tháng 1–10/2024 với tháng 1–10/2023 nếu đủ dữ liệu, kèm xu hướng toàn kỳ. Lấy 31/10/2024 làm mốc tạm cho chỉ tiêu gần nhất.
- [ ] **Tiêu chí phân khúc** — thử top 10% thu nhập trên hồ sơ hợp lệ, sau đó xét có chi ít nhất 9/12 tháng đủ quan sát. Thử điểm từ 740 và tần suất Credit thuộc 25% thấp nhất trong nhóm đủ điều kiện. Các ngưỡng ổn định, điểm tốt và ít dùng là giả định để kiểm tra độ nhạy.

## 6. Từ kết quả phân tích đến hành động

**Yêu cầu quản trị** — cân bằng tăng trưởng doanh thu qua chi tiêu thẻ và kiểm soát rủi ro nợ xấu. Ban lãnh đạo cần hiểu khách hàng, lựa chọn cách giữ chân và xây dựng bộ lọc để ưu tiên rà soát giao dịch. Báo cáo tối thiểu hai trang riêng, Marketing và Rủi ro. Có thể mở rộng sau EDA. Xem [lộ trình và cách drill-down](../KE_HOACH_AURORA_BANK.md).

**Một câu chuyện xuyên suốt** — từ danh mục toàn ngân hàng, chọn phân khúc có tiềm năng tăng mức sử dụng thẻ. Đo được bao nhiêu khách trong nhóm có lịch sử quan sát? Họ gặp trở ngại gì khi giao dịch? Khi chuyển sang trang Rủi ro, giữ nguyên phân khúc để xem tín hiệu cần xác minh trước khi thử chính sách. Không suy rộng hành vi của mẫu cho toàn danh mục.

### Ba hành động đề xuất để giảm lỗi PIN

[Kết quả kiểm tra ban đầu](02_data_understanding.md) ghi nhận 395 lượt Bad PIN trên 260 thẻ. Chip có số lượt lớn hơn, Swipe có tỷ lệ trên toàn bộ lượt của kênh cao hơn. Các phương án sau cần kiểm chứng thêm ở M5, chưa có kết quả đánh giá tác động.

| Hành động và đầu mối | Khi nào nên thử | Cách đo sau thử nghiệm |
|---|---|---|
| 1. Đội sản phẩm thẻ hướng dẫn khách truy cập chức năng hỗ trợ PIN an toàn trên kênh chính thức ngay sau lần báo sai | Nếu lỗi thường lặp trong thời gian ngắn. Kiểm chuỗi lỗi theo thẻ và thời điểm trước khi chọn nhóm | Tỷ lệ thẻ lặp Bad PIN trong 24 giờ sau lần đầu, so nhóm được hướng dẫn với quy trình hiện tại |
| 2. Vận hành ưu tiên kiểm thử luồng nhập PIN tại nhóm merchant có tỷ lệ lỗi cao kéo dài, kiểm tra thông báo và thử sửa hướng dẫn tại điểm chấp nhận thẻ | Nếu chênh lệch vẫn còn sau khi so cùng loại thẻ, kênh, quy mô và tháng. Xin thêm mã thiết bị để khoanh vùng | So số lượt Bad PIN trên 1.000 lượt yêu cầu PIN tại nhóm thí điểm và nhóm tương đồng. Khi thiếu cờ yêu cầu PIN, chỉ báo tỷ lệ trên lượt của kênh |
| 3. Chăm sóc khách hàng thử hỗ trợ chủ thẻ gặp lỗi lặp qua kênh đã xác thực, hướng dẫn đặt lại PIN theo quy trình ngân hàng | Nếu lỗi lặp qua nhiều ngày hoặc điểm chấp nhận thẻ. Phân biệt với sự cố chỉ ở một merchant | So tỷ lệ khách tái gặp lỗi trong 30 ngày và tỷ lệ có giao dịch không ghi lỗi sau hỗ trợ. Theo dõi khiếu nại |
 
### Hai chiến lược đề xuất để giữ chân khách hàng “siêu giàu”

Chưa có tài sản ròng hoặc phân hạng khách hàng chính thức. Trước mắt dùng tên **nhóm thu nhập cao có lịch sử chi đủ quan sát**. Không gắn nhãn tài sản cá nhân từ thu nhập. Xin tiêu chí xác nhận khách hàng giá trị cao của ngân hàng trước khi áp dụng thực tế.

| Chiến lược và đầu mối | Điều kiện lựa chọn | Cách đo |
|---|---|---|
| 1. VIP Care chủ động, ưu tiên xử lý sự cố thẻ và liên hệ khi tần suất sử dụng giảm so với chính khách đó | Đội chăm sóc xác nhận khách từng chi ổn định, có sụt giảm hoặc lỗi lặp. Loại trừ thiếu log và đổi thẻ | Tỷ lệ còn phát sinh chi sau 90 ngày, số ngày có chi và khiếu nại so với nhóm chăm sóc hiện tại |
| 2. Marketing và đối tác thử ưu đãi theo nhóm MCC mà phân khúc sử dụng thường xuyên, có giới hạn chi phí | Xác nhận hành vi lặp qua nhiều tháng và độ tập trung đủ rõ. Tránh chọn theo một giao dịch lớn | So tỷ lệ tiếp tục sử dụng thẻ, phần chi ròng tăng thêm và chi phí ưu đãi trên mỗi khách được giữ lại. Cần thêm dữ liệu chi phí và kết quả chiến dịch |

Đề xuất thời gian đo trên là giả định thử nghiệm. Chỉ so khách đủ thời gian theo dõi. Nếu triển khai, phân nhóm ngẫu nhiên khi khả thi, theo dõi cả sự cố và chi phí. Giữ nguyên các bước bảo mật. Chưa có dữ liệu sau can thiệp để nói rằng các phương án đã làm tăng doanh thu hoặc giảm nợ xấu.

## 7. Khi nào có thể chuyển sang Data Understanding?

Có thể chuyển bước khi mỗi câu chiến lược có người sử dụng, quyết định, tập quan sát và giới hạn rõ ràng. Việc chưa có lịch sử trả nợ chỉ chặn phần đánh giá phụ thuộc. Giai đoạn tiếp theo cần kiểm chứng độ bao phủ khách–thẻ–tháng, lập từ điển trường thực tế và xác định KPI nào đủ điều kiện đưa lên báo cáo.

**Tiêu chí thành công của dự án** là người đọc truy được từng kết luận về nguồn, chọn được hành động để thử hoặc biết vì sao cần chờ thêm bằng chứng. Theo kế hoạch, kết quả gồm tối thiểu 2 trang Power BI, 8 câu SQL, 3 đề xuất về PIN và 2 chiến lược giữ chân. Chưa có mục tiêu tăng chi hoặc giảm lỗi bằng con số do bên nghiệp vụ cung cấp. Hiệu quả thực tế cần được đo sau thử nghiệm.

**Nguồn đối chiếu** gồm [đề bài Word](../Docs/Đề%20bài.docx), [mô tả và câu hỏi ad hoc](../Docs/mô%20tả%20và%20đề%20bài,%20câu%20hỏi%20dữ%20liệu.txt), [4 bảng và 4 dictionary](../Raw%20data/) và [kế hoạch v0.5](../KE_HOACH_AURORA_BANK.md).
