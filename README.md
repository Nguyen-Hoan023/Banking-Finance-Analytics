# Aurora Bank Analytics

**Tăng trưởng chi tiêu thẻ, giữ chân khách hàng và quản trị rủi ro tín dụng**

`PostgreSQL` · `SQL` · `Power BI` · `DAX` ·`

<details>
<summary><strong>Mục lục</strong></summary>

- [01. Tóm tắt điều hành](#tom-tat)
- [02. Bối cảnh và câu hỏi kinh doanh](#boi-canh)
- [03. Nguồn dữ liệu và quy trình](#du-lieu)
- [04. Khám phá, làm sạch và chuẩn hóa](#kiem-tra)
- [05. Data Model và Star Schema](#mo-hinh)
- [06. Kết quả phân tích câu hỏi kinh doanh](#phan-tich)
- [07. Power BI Dashboard và Key Metrics](#dashboard)
- [08. Phát hiện và quyết định được hỗ trợ](#de-xuat)
- [09. Cấu trúc dự án](#tai-lap)

</details>

<a id="tom-tat"></a>

## 01. Tóm tắt điều hành

Aurora Bank là ngân hàng bán lẻ tại **Mỹ**, phục vụ hơn **2.000 khách hàng cá nhân**. Ngân hàng phát hành thẻ tín dụng (Credit), thẻ ghi nợ (Debit) và thẻ trả trước (Prepaid) thuộc bốn thương hiệu Visa, Mastercard, American Express và Discover.

Kho dữ liệu của ngân hàng lưu trữ khoảng **1,3 triệu giao dịch thẻ** cùng thông tin về đơn vị chấp nhận thẻ và đặc điểm nhân khẩu học của khách hàng. Báo cáo sử dụng phần dữ liệu được cung cấp trong [bốn tệp nguồn](#du-lieu).

Chi tiêu qua thẻ gần như đi ngang so với cùng kỳ, nhưng mức giảm rõ hơn khi tách riêng chuyển tiền. Báo cáo cũng xác định nhóm khách hàng có thu nhập cao và chi tiêu đều, nhóm thẻ cần ưu tiên hỗ trợ khi nhập sai PIN và các hồ sơ cần rà soát trước khi xét tăng hạn mức.

<a id="boi-canh"></a>

## 02. Bối cảnh và câu hỏi kinh doanh

Trong giai đoạn chuyển đổi số, Aurora Bank cần cân bằng giữa mục tiêu tăng trưởng doanh thu thông qua chi tiêu thẻ và quản trị rủi ro nợ xấu. Ban lãnh đạo yêu cầu đội ngũ Data Analytics thực hiện báo cáo chuyên sâu để định hình lại chân dung khách hàng và xây dựng bộ lọc rủi ro giao dịch.

**Nhiệm vụ của đội ngũ phân tích** là xây dựng dashboard quản trị từ nhật ký giao dịch (Transaction Logs), dữ liệu định danh khách hàng (KYC) và lịch sử tín dụng. Dashboard hỗ trợ ngân hàng ra quyết định cấp hạn mức, cá nhân hóa hoạt động marketing và phát hiện các dấu hiệu gian lận tài chính.

| Bộ phận | Câu hỏi kinh doanh |
|---|---|
| Ban điều hành | Tổng chi thay đổi do số khách, tần suất hay giá trị mỗi lượt? Chuyển tiền đóng góp bao nhiêu vào biến động này? |
| Marketing | Khách hàng nào duy trì mức chi cao? Ngành hàng nào phù hợp để thử ưu đãi giữ chân? |
| Vận hành thẻ | Thẻ nào cần xác minh trước khi đóng? Nên ưu tiên xử lý lỗi PIN ở đâu? |
| Quản trị rủi ro | Hồ sơ nào cần rà soát trước khi tăng hạn mức? Giao dịch nào có dấu hiệu bất thường về địa điểm hoặc số tiền? |

<a id="du-lieu"></a>

## 03. Nguồn dữ liệu và quy trình

Bộ dữ liệu phân tích gồm bốn tệp CSV và bốn từ điển dữ liệu. Tệp giao dịch có **157.224 lượt thử trong 34 tháng**, từ tháng 1/2022 đến hết tháng 10/2024. Các chỉ số giao dịch trong báo cáo chỉ tính trên phạm vi này.

| Bảng nguồn | Số dòng | Mỗi dòng đại diện cho |
|---|---:|---|
| `users_data` | 2.000 | Một khách hàng với thông tin nhân khẩu học, thu nhập năm, tổng nợ và điểm tín dụng |
| `cards_data` | 6.146 | Một thẻ, chủ thẻ, loại thẻ, hạn mức và thời gian hiệu lực ghi nhận |
| `transactions_data` | 157.224 | Một lượt giao dịch, kể cả lượt ghi lỗi, hoàn tiền và số tiền bằng 0 |
| `mcc_codes` | 109 | Một mã ngành của đơn vị chấp nhận thẻ (MCC) |

> **Phạm vi quan sát** · Từ 01/01/2022 đến 31/10/2024, tệp giao dịch chỉ bao phủ **303/2.000 khách** và **896/6.146 thẻ**. Kết quả hành vi mô tả nhóm này. Phân tích hồ sơ tín dụng sử dụng đủ 2.000 khách.

```text
4 tệp CSV → PostgreSQL → Kiểm tra và chuẩn hóa → Đối chiếu
                                                  ├── SQL → Trả lời các câu hỏi trực tiếp
                                                  └── 5 view → Power BI → DAX → Kiểm thử
```

Các bước chuẩn hóa chạy trực tiếp trên bảng PostgreSQL. [Mã kiểm tra bằng Python và pandas](PowerBI/09_KPI/verify_csv.py) đọc lại bốn CSV gốc để đối chiếu độc lập với kết quả báo cáo.

<a id="kiem-tra"></a>

## 04. Khám phá, làm sạch và chuẩn hóa

### Những vấn đề ảnh hưởng đến kết quả

| Phát hiện | Cách xử lý | Ảnh hưởng đến báo cáo |
|---|---|---|
| Số tiền và thời gian ở nhiều định dạng | Đổi các trường tiền sang `numeric`, chuyển thời điểm giao dịch thành `timestamp` | Tính đúng tổng tiền và khoảng cách giữa các lượt |
| 18 lượt có hai mã lỗi | Đếm theo mã giao dịch khi tính tỷ lệ lỗi, tách từng mã khi phân tích nguyên nhân | Tránh đếm trùng lượt |
| 45 vĩ độ không đọc được dưới dạng số | Để trống vĩ độ sai, giữ hồ sơ và kinh độ hợp lệ | Tránh đặt khách sai vị trí |
| 109 mã ngành chỉ có 108 mô tả khác nhau | Ghép mã với mô tả khi tạo nhãn | Hai ngành trùng tên vẫn được tính riêng |
| 31 thẻ có hạn mức bằng 0 | Giữ thẻ, kiểm tra tổng hạn mức theo khách trước khi chia | Phân biệt hạn mức bằng 0 với mức chi bằng 0 |
| 106.870 lượt sau tháng hết hạn ghi trên thẻ | Giữ giao dịch và đánh dấu để xác minh gia hạn | Không loại phần lớn lịch sử chi vì thông tin thẻ có thể chưa cập nhật |

### Quy ước tính chỉ tiêu sau chuẩn hóa

| Chỉ tiêu toàn kỳ | Cách tính | Kết quả |
|---|---|---:|
| Tổng chi | Cộng 146.292 khoản dương không ghi lỗi, gồm 575.740 USD chuyển tiền | 7.533.887,55 USD |
| Hoàn tiền | Lấy giá trị tuyệt đối của tổng các khoản âm không ghi lỗi | 827.183,00 USD |
| Chi ròng | Tổng chi trừ hoàn tiền | 6.706.704,55 USD |
| Chi bình quân mỗi lượt | Tổng chi chia cho số lượt chi dương không ghi lỗi | 51,50 USD |
| Tỷ lệ lỗi | Số lượt có ít nhất một mã lỗi chia cho tất cả lượt thử | 1,74% |

Chi tiêu phản ánh mức sử dụng thẻ. Để tính doanh thu và giá trị vòng đời khách hàng cần thêm dữ liệu về phí, lãi, chi phí phục vụ và thời gian duy trì quan hệ.

[59 phép kiểm tra dữ liệu](Documentation/05_4_final_validation_results.csv) đều đạt. Sau khi nối giao dịch với khách hàng, thẻ và mã ngành, số lượt vẫn là **157.224** và tổng số tiền có dấu, gồm cả lượt ghi lỗi, vẫn là **6.874.483,49 USD**. Hai mốc này dùng để kiểm tra việc nối bảng có làm mất hoặc nhân đôi giao dịch hay không.

<a id="mo-hinh"></a>

## 05. Data Model và Star Schema

Star Schema gồm một bảng giao dịch ở trung tâm và bốn bảng chiều. Mỗi dòng giao dịch đại diện cho một lượt thử, kể cả khi lượt đó ghi nhận nhiều mã lỗi.

![Star Schema trong Power BI với FactTransaction liên kết với DimCustomer, DimCard, DimDate và DimMCC](PowerBI/images/modeling.png)

Bộ lọc đi từ mỗi bảng chiều đến bảng giao dịch qua quan hệ một–nhiều. Bảng lịch nối với ngày giao dịch đã bỏ phần giờ. Hạn mức nằm ở bảng thẻ để tránh cộng lặp theo số lần sử dụng. Bảng khách hàng giữ đủ hồ sơ kể cả khi khách chưa có giao dịch trong kỳ.

Các view báo cáo loại số thẻ, mã bảo mật, địa chỉ và tọa độ nhà riêng. Dữ liệu gốc, tệp Power BI có dữ liệu nhúng và kết quả cấp cá nhân cần được kiểm soát quyền truy cập.

[SQL tạo mô hình](SQL/06_data_modeling/01_create_views.sql) · [38 phép kiểm tra khóa, số dòng và giá trị](SQL/06_data_modeling/02_validate_views.sql)

<a id="phan-tich"></a>

## 06. Kết quả phân tích câu hỏi kinh doanh

### Khách hàng thường chi vào đâu?

Trong 34 tháng, 10 ngành dẫn đầu chiếm **57,56%** tổng chi (4.336.693,27 USD). Trạm xăng đứng đầu về giá trị với **632.671,41 USD** qua 13.209 lượt. Siêu thị có nhiều lượt hơn, đạt **18.140 lượt** với 490.558,89 USD. Chuyển tiền đứng thứ hai về giá trị, nên cần tách riêng khi đánh giá nhu cầu mua sắm.

<details>
<summary>Xem 10 ngành có tổng chi cao nhất trong 34 tháng</summary>

| MCC | Ngành | Lượt chi | Tổng chi (USD) |
|---|---|---:|---:|
| 5541 | Trạm xăng | 13.209 | 632.671,41 |
| 4829 | Chuyển tiền | 6.912 | 575.740,00 |
| 5411 | Cửa hàng thực phẩm và siêu thị | 18.140 | 490.558,89 |
| 5499 | Cửa hàng thực phẩm khác | 14.126 | 467.511,21 |
| 5300 | Câu lạc bộ bán sỉ | 7.396 | 456.922,65 |
| 5912 | Nhà thuốc | 8.855 | 418.424,35 |
| 4900 | Điện, nước và tiện ích | 3.007 | 349.865,29 |
| 5311 | Cửa hàng bách hóa | 5.798 | 327.471,57 |
| 5812 | Nhà hàng và quán ăn | 11.560 | 310.979,57 |
| 4814 | Viễn thông | 2.746 | 306.548,33 |

</details>

### Nhóm chi nhiều nhất tháng 10 có còn dẫn đầu khi xét cả 24 tháng?

Tháng 10/2024, 10 khách chi nhiều nhất đóng góp **29.819,39 USD**, tương đương **12,96%** tổng chi tháng. Nhóm này gồm 5 nữ và 5 nam, thu nhập năm trung vị 67.595,50 USD.

Từ 11/2022 đến 10/2024, 10 khách dẫn đầu về chi tích lũy đóng góp **574.417,01 USD** (10,81% tổng chi 24 tháng). **Sáu người** có mặt trong cả hai danh sách. Với bốn người còn lại của tháng 10, cần xem lịch sử từng tháng để phân biệt mức chi tăng đều với khoản chi lớn đơn lẻ.

### Nên rà soát thẻ nào trước khi đề xuất đóng thẻ?

Có **5.250 thẻ** mở trên hai năm nhưng không ghi nhận giao dịch trong kỳ. Trong đó, **244 thẻ thuộc 172 khách vẫn dùng thẻ khác**. Nên kiểm tra lịch sử thay thẻ và gia hạn của nhóm này trước. Với 5.006 thẻ còn lại, dữ liệu thiếu cả lịch sử của chủ thẻ nên chưa đủ căn cứ đề xuất đóng thẻ.

### Khoảng nghỉ trên 30 ngày có đủ để cảnh báo khách rời bỏ?

**14/303 khách** từng nghỉ hơn 30 ngày giữa hai lượt thử. Cả 14 đều có lượt thử trong tháng 10/2024. Để nhận diện nguy cơ rời bỏ tại ngày chốt, cần so thời gian từ lần chi gần nhất với nhịp chi thường lệ của từng người.

### Tỷ lệ lỗi là bao nhiêu và lỗi nào phổ biến nhất?

Trong 157.224 lượt thử, **2.738 lượt ghi lỗi (1,74%)**. Thiếu số dư là lý do phổ biến nhất với 1.773 lần. Có 18 lượt mang hai mã nên tổng số lần xuất hiện mã lỗi là **2.756**.

| Nhóm nguyên nhân | Chi tiết số lần xuất hiện | Tổng số mã ghi nhận |
|---|---|---:|
| Số dư tài khoản | Thiếu số dư (1.773) | 1.773 |
| Xác thực PIN | Sai PIN (395) | 395 |
| Kỹ thuật | Lỗi kỹ thuật (329) | 329 |
| Thông tin thanh toán | Sai số thẻ (97), hạn thẻ (74), mã bảo mật (71), mã bưu chính (17) | 259 |

Chuyển tiền có tỷ lệ lỗi **3,11%**, so với **1,26%** ở siêu thị. Riêng thiếu số dư đã xuất hiện trong 179/226 lượt lỗi chuyển tiền. Để đánh giá sự cố hệ thống, nên bắt đầu từ 329 lượt có mã lỗi kỹ thuật trên toàn bộ các ngành.

### Khách hàng chi bao nhiêu so với hạn mức tín dụng?

Trong 30 ngày kết thúc ngày 31/10/2024, ba tỷ lệ chi trên hạn mức cao nhất là **33,57%**, **24,77%** và **19,97%**. Mỗi người chỉ có một thẻ tín dụng và cả ba thẻ đều đã qua tháng hết hạn ghi trong danh mục. Cần kiểm tra thông tin gia hạn trước khi sử dụng các tỷ lệ này để xếp thứ tự rà soát. [Xem cách chọn mẫu và trung vị trên dashboard](#rui-ro).

### Có bao nhiêu khách giao dịch tại ít nhất ba bang trong cùng một ngày?

Có **31 khách** với **32 trường hợp** thỏa điều kiện. Một người xuất hiện ở hai ngày khác nhau. Quy tắc gộp mọi thẻ của cùng khách và cả giao dịch trực tuyến. Để kiểm tra nghi vấn sử dụng thẻ trái phép, cần xác minh các lượt có cùng thẻ hay không, thời gian giữa các lượt và địa điểm giao dịch trực tiếp.

### Những khoản chi nào vượt xa mức thông thường của ngành?

Trong 146.292 lượt chi dương không ghi lỗi, **7.314 lượt** vượt phân vị 95 của ngành tương ứng. Các khoản này chiếm khoảng **5% số lượt** nhưng đạt **1.132.519,76 USD**, tương đương **15,03% tổng chi**. Ngưỡng này giúp chọn giao dịch cần rà soát. Dữ liệu chưa có kết quả điều tra để xác định tỷ lệ gian lận.

<a id="dashboard"></a>

## 07. Power BI Dashboard và Key Metrics

[Tổng quan](#tong-quan) · [Khách hàng](#khach-hang) · [Thẻ và trải nghiệm](#the) · [Rủi ro](#rui-ro)

<a id="tong-quan"></a>

### Tổng quan và tăng trưởng chi tiêu thẻ

![Tổng quan chi tiêu thẻ, so sánh cùng kỳ, ngành hàng và bang dẫn đầu](PowerBI/images/tổng%20quan.png)

*Các thẻ chỉ số hiển thị toàn kỳ 01/2022–10/2024. Biểu đồ đường và bảng so sánh dùng cùng 10 tháng đầu năm.*

| Chỉ tiêu | 10 tháng đầu 2023 | 10 tháng đầu 2024 | Thay đổi |
|---|---:|---:|---:|
| Khách có chi | 302 | 301 | −1 |
| Lượt chi | 43.157 | 42.905 | −252 |
| Chuyển tiền (USD) | 169.180,00 | 172.900,00 | +3.720,00 |
| Chi ngoài chuyển tiền (USD) | 2.047.656,23 | 2.043.362,61 | −4.293,62 |
| **Tổng chi (USD)** | **2.216.836,23** | **2.216.262,61** | **−573,62** |

Trong 10 tháng đầu năm 2024, số lượt chi giảm **252 lượt** so với cùng kỳ. Giá trị bình quân mỗi lượt tăng từ 51,37 lên 51,66 USD, bù gần hết phần sụt giảm. Chuyển tiền tăng 3.720 USD nên tổng chi chỉ giảm 573,62 USD, trong khi phần chi ngoài chuyển tiền giảm 4.293,62 USD.

**Viễn thông giảm mạnh nhất, từ 97.971,35 xuống 88.930,39 USD.** Số khách giảm từ 263 xuống 257, số lượt thanh toán giảm từ 848 xuống 799 và giá trị bình quân mỗi lượt giảm từ 115,53 xuống 111,30 USD. Riêng mức giảm 9.040,96 USD của ngành này đã lớn hơn mức giảm chung ngoài chuyển tiền. Một phần chênh lệch được bù bởi các ngành tăng trưởng, trong đó các cửa hàng thực phẩm khác tăng 7.517,33 USD.

Trong các giao dịch trực tiếp có mã bang Mỹ hợp lệ, California dẫn đầu với **906.367,59 USD**, tiếp theo là Texas và New York. Đây là bang của điểm bán. Tệp giao dịch không có tọa độ GPS.

<a id="khach-hang"></a>

### Khách hàng và cơ hội giữ chân

![Phân khúc khách theo thu nhập, so sánh cơ cấu chi và điều kiện chọn ứng viên VIP](PowerBI/images/khách%20hàng.png)

Trong nhóm 10% thu nhập cao nhất, **23/200 khách** có chi ít nhất 9 tháng trong kỳ 11/2023–10/2024. Cả 23 đều chi đủ 12 tháng, gồm 13 nữ và 10 nam, tuổi trung vị 50. Với 177 người còn lại, tệp không ghi nhận lượt thử nào trong kỳ xét VIP nên chưa thể đánh giá mức độ gắn bó. Tiêu chí VIP dựa trên thu nhập và hoạt động thẻ vì dữ liệu thiếu tài sản ròng.

Nhà hàng chiếm **7,56%** chi tiêu của nhóm VIP so với **4,16%** toàn mẫu cùng kỳ. Đây là cơ sở để thử ưu đãi ăn uống. Riêng so sánh theo thế hệ còn hạn chế vì cả 236 hồ sơ sinh từ năm 1997 trở đi đều thiếu lịch sử giao dịch.

<a id="the"></a>

### Thẻ và trải nghiệm giao dịch

![Bộ lọc thẻ, phân bổ mã lỗi và tỷ lệ sai PIN theo tháng và phương thức giao dịch](PowerBI/images/thẻ%20và%20trải%20nghiệm.png)

| Thẻ có giao dịch | Lượt thử | Lượt lỗi | Lượt sai PIN |
|---:|---:|---:|---:|
| 896 / 6.146 | 157.224 | 2.738 | 395 |

**Trải nghiệm.** Có 198 khách gặp lỗi PIN. Riêng thẻ ghi nợ dùng chip chiếm **264/395 lượt sai PIN**. Trên 1.000 lượt thử, kênh quẹt thẻ ghi nhận 3,73 lượt sai, cao hơn kênh chip (2,61). Tuy vậy, kênh chip có nhiều lượt sai hơn (293 so với 102). Mẫu số gồm mọi lượt thử trong kênh vì chưa biết lượt nào yêu cầu PIN.

**Hiệu quả thẻ.** Trong nhóm thẻ có chi, khách dùng thẻ ghi nợ thường xuyên hơn, nhưng chi bình quân mỗi thẻ tín dụng cao hơn **19,15%**.

| Loại thẻ | Thẻ có chi | Lượt chi/thẻ | USD/thẻ |
|---|---:|---:|---:|
| Ghi nợ | 524 | 177,35 | 8.315,31 |
| Tín dụng | 297 | 150,53 | 9.908,00 |
| Ghi nợ trả trước | 75 | 115,41 | 3.119,88 |

<a id="rui-ro"></a>

### Tín dụng và cảnh báo giao dịch

![Ma trận điểm tín dụng và tỷ số nợ trên thu nhập, cảnh báo giao dịch và tỷ lệ chi trên hạn mức](PowerBI/images/rủi%20ro.png)

**Ma trận tài chính.** Trong nhóm 25% có tỷ số nợ trên thu nhập năm cao nhất, 27 khách thuộc nhóm Poor và 109 thuộc nhóm Fair. Tổng cộng **136 hồ sơ (6,8%)** cần rà soát. Tỷ số dùng tổng nợ chia cho thu nhập năm. Thiếu nghĩa vụ trả nợ hằng tháng nên không áp ngưỡng DTI tháng 40%.

**Chi trên hạn mức.** Từ 02/10 đến 31/10/2024, trong 1.313 chủ thẻ tín dụng có 1.301 người có hạn mức dương và 181 người có chi. **179 người** thỏa cả hai điều kiện. Trung vị tỷ lệ chi 30 ngày trên tổng hạn mức từng người là **1,96%**. Chỉ số này chưa phản ánh dư nợ, tình trạng quá hạn hay xác suất vỡ nợ.

[166 phép thử chỉ số Power BI](PowerBI/11_Validation/QA_V2.csv) đều đạt trong lần kiểm tra đã lưu.

<a id="de-xuat"></a>

## 08. Phát hiện và quyết định được hỗ trợ

### 8.1. Cải thiện trải nghiệm giao dịch và giảm lỗi PIN

Trong 157.224 lượt thử, **2.738 lượt ghi lỗi (1,74%)** và 98,26% không ghi lỗi. Có 198 khách gặp lỗi PIN. Thẻ ghi nợ dùng chip chiếm **264/395 lượt sai PIN (66,84%)**, nên đội vận hành có thể ưu tiên nhóm này để giảm số lần gián đoạn thanh toán.

Kênh quẹt thẻ có tỷ lệ sai PIN cao hơn kênh chip (3,73 so với 2,61 trên 1.000 lượt thử). Khi kiểm tra điểm bán, cần so sánh cùng loại thẻ và phương thức giao dịch.

| Mục tiêu | Thử nghiệm | Chỉ số đánh giá |
|---|---|---|
| Giảm sai PIN lần hai | Hiển thị hướng dẫn sau lần sai đầu tiên, ưu tiên thẻ ghi nợ dùng chip | Tỷ lệ lặp lỗi trên cùng thẻ trong 24 giờ |
| Tìm điểm bán có lỗi kéo dài | So sánh các điểm bán cùng kênh và loại thẻ, kiểm tra thiết bị tại nơi có tỷ lệ cao nhiều tuần | Lượt sai PIN trên 1.000 lượt thử trước và sau kiểm tra |
| Hỗ trợ khách thường xuyên sai PIN | Mời khách đặt lại PIN qua ứng dụng sau khi xác thực | Tỷ lệ hoàn tất đặt lại và giao dịch tiếp theo không ghi lỗi |

### 8.2. Chiến lược giữ chân khách hàng giá trị cao (VIP Care)

**Chọn khách hàng nào?** Aurora Bank có thể mời **23 khách** vào chương trình chăm sóc thử nghiệm. Họ thuộc nhóm 10% thu nhập năm cao nhất trong 2.000 hồ sơ (ngưỡng phân vị 90 là 68.765,20 USD) và có ít nhất một khoản chi dương không ghi lỗi trong tối thiểu 9 tháng từ 11/2023 đến 10/2024. Cả 23 người đều chi đủ 12 tháng, đóng góp **339.556 USD**, tương đương **12,76%** tổng chi cùng kỳ.

Đây là nhóm thu nhập cao có hoạt động thẻ ổn định. Chưa có dữ liệu tài sản ròng để xác nhận khách hàng “siêu giàu”. Với 177 hồ sơ thu nhập cao còn lại, cần xác minh độ đầy đủ của lịch sử giao dịch trước khi đánh giá mức độ gắn bó.

| Chỉ số trong 12 tháng | VIP | Khách có chi còn lại |
|---|---:|---:|
| Số khách | 23 | 278 |
| Tỷ trọng khách có chi | 7,64% | 92,36% |
| Tổng chi (USD) | 339.556,00 | 2.321.323,96 |
| Chi bình quân mỗi khách (USD) | 14.763,30 | 8.350,09 |
| Lượt chi mỗi khách mỗi tháng | 16,72 | 14,04 |
| Giá trị trung bình mỗi lượt (USD) | 73,58 | 49,56 |
| Tỷ trọng chi tại nhà hàng | 7,56% | 3,66% |

Khách VIP chi bình quân cao hơn **76,8%** so với 278 khách còn lại. Họ giao dịch thường xuyên hơn 19,1% và chi nhiều hơn 48,45% mỗi lượt.

**1. Thử ưu đãi nhà hàng theo thói quen chi tiêu.** Nhà hàng và quán ăn (MCC 5812) chiếm 7,56% tổng chi của nhóm VIP, so với 3,66% ở nhóm khách còn lại. Tuy nhiên, ba khách đóng góp 55,26% số tiền ăn uống của cả nhóm. Marketing nên thử hoàn tiền có giới hạn hoặc tặng điểm tại nhà hàng đối tác cho **13 khách có chi ở ngành này ít nhất 10 trong 12 tháng**. Với 10 khách còn lại, chọn ngành họ sử dụng đều nhất và xác nhận nhu cầu trước khi gửi ưu đãi.

Có 18/23 khách sử dụng ít nhất hai thẻ. Ngân hàng có thể cho phép tích điểm chung theo khách hàng.

**2. Chủ động hỗ trợ khi khách giảm sử dụng thẻ.** Mỗi tháng, đội chăm sóc khách hàng so số lượt chi của từng người với trung vị sáu tháng trước. Nếu tần suất giảm hai tháng liên tiếp, chuyên viên kiểm tra lỗi giao dịch và tình trạng thẻ, sau đó liên hệ để tìm hiểu nguyên nhân. Ưu tiên xử lý trở ngại giao dịch trước khi đề xuất quyền lợi mới.

| Thử nghiệm | Cách đánh giá |
|---|---|
| Ưu đãi theo ngành | Theo dõi tỷ lệ sử dụng ưu đãi, số lượt chi tăng thêm và chi phí ưu đãi trên mỗi lượt tăng thêm so với nhóm tương đồng chưa nhận ưu đãi. |
| Chăm sóc chủ động | Theo dõi số khách phục hồi tần suất và số khách còn phát sinh chi trong ngày 61–90 sau khi liên hệ. |

Với 23 khách, nên triển khai theo từng đợt và báo cáo cả số người lẫn tỷ lệ. Các ngưỡng chọn ưu đãi và cảnh báo giảm sử dụng là đề xuất thử nghiệm, chưa được kiểm chứng bằng kết quả chiến dịch.

### 8.3. Quản trị rủi ro tín dụng và phòng ngừa gian lận

**Rà soát tín dụng.** Trong 429 khách có điểm dưới 670, **136 người (6,8% toàn danh mục)** thuộc nhóm 25% có tỷ số nợ trên thu nhập năm cao nhất. Ưu tiên xác minh nghĩa vụ trả nợ và tình trạng quá hạn của nhóm này.

**Rà soát hạn mức.** Trong 156 khách có giao dịch bằng thẻ tín dụng mỗi tháng suốt 12 tháng cuối, 15 người đạt từ 740 điểm và có tần suất chi thuộc 25% thấp nhất. Nên hỏi về nhu cầu sử dụng trước. Việc xét tăng hạn mức cần thêm lịch sử thu nhập, bằng chứng tất toán, tình trạng quá hạn và xác nhận thẻ còn hiệu lực.

**Sàng lọc giao dịch nghi vấn**

| Phát hiện | Quy mô | Hướng xử lý |
|---|---:|---|
| Khoản chi vượt phân vị 95 của ngành | 7.314 lượt, chiếm 15,03% tổng chi | Đối chiếu với thói quen chi tiêu của từng khách |
| Giao dịch tại ít nhất ba bang trong ngày | 32 trường hợp ở 31 khách | Kiểm tra cùng thẻ, thời gian và kênh giao dịch trực tiếp |
| Thông tin địa điểm bất nhất | 138 lượt | Xác minh dữ liệu điểm bán trước khi đánh giá rủi ro |

Ưu tiên xác minh các giao dịch có nhiều tín hiệu đồng thời. Theo dõi tỷ lệ cảnh báo đúng và tỷ lệ báo động giả khi có kết quả điều tra. Dữ liệu hiện tại chưa xác nhận gian lận hay vỡ nợ.

### 8.4. Thúc đẩy tăng trưởng chi tiêu

Trong 10 tháng đầu năm 2024, tổng chi giảm 0,026% so với cùng kỳ. Loại trừ chuyển tiền, mức giảm là **4.293,62 USD**. Riêng viễn thông giảm 9.040,96 USD. Marketing có thể thử ưu đãi thanh toán hóa đơn tự động và đo số lượt chi tăng thêm so với nhóm đối chứng.

### 8.5. Tối ưu hiệu quả quản lý danh mục thẻ

Trong 5.250 thẻ không ghi nhận giao dịch, **244 thẻ thuộc 172 khách vẫn dùng thẻ khác**. Ưu tiên xác minh tình trạng thay thẻ, gia hạn và nhu cầu sử dụng trước khi đề xuất kích hoạt lại hoặc đóng thẻ. Theo dõi tỷ lệ tái kích hoạt và chi phí duy trì tiết kiệm được.

<a id="tai-lap"></a>

## 09. Cấu trúc dự án

| Thư mục | Nội dung |
|---|---|
| `Docs/` | Đề bài, mô tả dữ liệu và yêu cầu nghiệp vụ |
| `Raw data/` | Bốn bảng nguồn và bốn từ điển dữ liệu |
| [SQL](SQL/) | Tạo bảng, kiểm tra, làm sạch, phân tích và tạo mô hình |
| [Documentation](Documentation/) | Quy ước, kết quả phân tích và hướng dẫn triển khai |
| `PowerBI/` | Báo cáo, ảnh, mã DAX và [kết quả kiểm thử](PowerBI/11_Validation/) |

[Từ điển dữ liệu](Documentation/05_data_dictionary.csv) · [Phân tích khám phá](Documentation/06_eda_report.md) · [Định nghĩa KPI](Documentation/09_2_kpi_dictionary.md) · [Công thức DAX](Documentation/09_3_dax_catalog.md) · [Ảnh báo cáo](PowerBI/images/)

<details>
<summary>Thứ tự thực hiện trên PostgreSQL, pgAdmin 4 và Power BI Desktop</summary>

1. Chuẩn bị bốn CSV được phép sử dụng. Tạo cơ sở dữ liệu trống `aurora_bank` trên PostgreSQL 18. Theo [hướng dẫn nhập dữ liệu](Documentation/03_database_setup_pgadmin.md), tạo bảng và nạp lần lượt khách hàng, MCC, thẻ, giao dịch. Chọn UTF-8 và bật dòng tiêu đề.
2. Chạy [kiểm tra nguồn](SQL/03_data_cleaning/01_source_validation.sql). Trong [phần làm sạch](SQL/03_data_cleaning/), chạy lần lượt các tệp `02_users_in_place.sql`, `03_cards_in_place.sql`, `04_mcc_in_place.sql` và `06_transactions_in_place.sql`. Ba tệp đầu mặc định hoàn tác. Muốn lưu, chỉ chạy đến hết phần kiểm tra, bỏ qua `ROLLBACK` và chạy riêng `COMMIT` trong cùng phiên. Tệp giao dịch tự lưu khi kiểm tra đạt.
3. Chạy [kiểm tra cuối](SQL/03_data_cleaning/08_final_data_validation.sql). Trong [thư mục SQL](SQL/), phần 04 dùng để khám phá dữ liệu và phần 05 trả lời các câu hỏi trực tiếp.
4. Trong [phần mô hình](SQL/06_data_modeling/), chạy lần lượt kiểm tra đầu vào, [tạo năm view](SQL/06_data_modeling/01_create_views.sql), kiểm tra mô hình và bộ lọc. Theo [hướng dẫn kết nối](Documentation/08_implementation.md), nhập năm view vào Power BI, thiết lập quan hệ và đánh dấu bảng ngày.
5. Sau khi làm mới dữ liệu, bỏ các bộ lọc và đối chiếu 157.224 lượt thử, 146.292 lượt chi và 6.706.704,55 USD chi ròng. Có thể chạy `python PowerBI/09_KPI/verify_csv.py` từ thư mục gốc với Python 3 và pandas để kiểm tra độc lập.

</details>

[↑ Về tóm tắt điều hành](#tom-tat)
