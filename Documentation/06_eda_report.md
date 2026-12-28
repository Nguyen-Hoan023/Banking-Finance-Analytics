# Aurora Bank | Báo cáo khám phá dữ liệu E01–E10

**Giai đoạn 06 · 01/01/2022–31/10/2024 · 34 tháng**  
Đối tượng sử dụng gồm Ban điều hành, Marketing, đội Thẻ, Vận hành và Rủi ro.

## Tóm tắt điều hành

**Chi tiêu gần như đi ngang trong 10 tháng đầu năm 2024.** So với cùng kỳ 2023, khách hàng thực hiện ít hơn 252 lượt chi. Giá trị bình quân mỗi lượt tăng từ 51,37 lên 51,66, bù phần lớn mức giảm. Tổng chi giảm 573,62 (0,026%). Khi tách chuyển tiền, phần còn lại giảm 4.293,62. Ưu tiên tìm ngành hàng và nhóm khách giảm tần suất.

**Chi tiêu phân bổ trên nhiều khách hàng.** Cần 187 trong 303 khách có chi để đạt 80% giá trị. Khi lập kế hoạch giữ chân, nên xét thêm khách từng chi đều nhưng gần đây giảm sử dụng bên cạnh nhóm VIP. Với thẻ, Debit dẫn về tần suất còn Credit dẫn về giá trị bình quân trên thẻ có chi.

**Đội vận hành có hai ưu tiên khác nhau.** Để giảm số lượt lỗi PIN, nên bắt đầu với Chip Debit vì nhóm này chiếm 264/395 lượt. Để điều tra tỷ lệ cao, kiểm tra Swipe Prepaid theo merchant và tháng trước khi can thiệp vì chỉ có 10 lượt lỗi.

> **Phạm vi diễn giải.** Nhật ký bao phủ 303/2.000 khách (15,15%) và 896/6.146 thẻ (14,58%). Kết quả hành vi chỉ mô tả mẫu quan sát. Các phân tích tài chính E03 và E09 sử dụng đủ 2.000 hồ sơ. Số tiền trình bày theo đơn vị tiền trong nguồn. Chưa có xác nhận quyết toán, doanh thu phí hay nhãn vỡ nợ.

## Chỉ số toàn kỳ

| Chỉ số | Kết quả | Quy ước |
|---|---:|---|
| Lượt thử | 157.224 | Mỗi ID giao dịch một lần |
| Lượt ghi lỗi | 2.738 (1,74%) | Gồm 18 lượt có nhiều mã lỗi |
| Lượt chi | 146.292 | Số tiền dương, không ghi lỗi |
| Tổng chi | 7.533.887,55 | Gồm chuyển tiền và lượt sau tháng hết hạn ghi nhận |
| Hoàn tiền | 827.183,00 | Trị tuyệt đối của 8.075 khoản âm không ghi lỗi |
| Chi ròng | 6.706.704,55 | Tổng chi trừ hoàn tiền |
| Chi bình quân tháng | 221.584,93 | Tổng chi chia 34 tháng |

## 1. Tăng trưởng và ảnh hưởng của kỳ so sánh · E01–E02

### E01 · Chênh lệch giữa hai tháng cực trị thu hẹp khi tính theo ngày

| Tháng | Lượt thử | Lượt chi | Tổng chi | Chi ròng | Chi/ngày lịch |
|---|---:|---:|---:|---:|---:|
| 02/2023 · thấp nhất | 4.272 | 4.006 | 196.827,95 | 175.739,95 | 7.029,57 |
| 07/2023 · cao nhất | 4.855 | 4.517 | 238.987,45 | 213.741,45 | 7.709,27 |

Tổng tháng 7 cao hơn tháng 2 khoảng 21,42%. Khi chia cho 31 và 28 ngày tương ứng, chênh lệch còn 9,67%. Độ dài tháng ảnh hưởng đến so sánh. Hai tháng cực trị chưa đủ để kết luận có mùa vụ. Nên so cùng tháng qua các năm và xem thêm số lượt mỗi ngày.

### E02 · Giá trị mỗi lượt tăng trong khi số lượt giảm

Chỉ dùng tháng 1–10 vì tệp kết thúc vào tháng 10/2024. Một khách được đếm một lần trong mỗi kỳ có chi.

| Năm | Khách có chi | Lượt chi | Lượt/khách | Giá trị/lượt | Tổng chi | Chi ròng |
|---|---:|---:|---:|---:|---:|---:|
| 2022 | 303 | 43.048 | 142,07 | 51,58 | 2.220.413,13 | 1.980.147,13 |
| 2023 | 302 | 43.157 | 142,90 | 51,37 | 2.216.836,23 | 1.971.865,23 |
| 2024 | 301 | 42.905 | 142,54 | 51,66 | 2.216.262,61 | 1.972.534,61 |

**Đối chiếu bổ sung từ CSV cho 2024 so với 2023.** Chuyển tiền dương không ghi lỗi tăng 3.720,00 (169.180 → 172.900). Phần chi ngoài MCC 4829 giảm từ 2.047.656,23 xuống 2.043.362,61. Hai biến động cộng lại bằng −573,62. Hoàn tiền giảm 1.243,00 nên chi ròng vẫn tăng 669,38. Số khách có chi giảm một người chưa đủ để kết luận khách rời bỏ.

## 2. Khách hàng và mức độ tập trung · E03–E04

### E03 · Dư nợ tăng theo nhóm thu nhập, điểm tín dụng ít khác biệt

Mỗi nhóm có 400 hồ sơ, xếp theo thu nhập năm tăng dần. Biên dưới và trên là số quan sát của mẫu.

| Nhóm | Thu nhập năm | Nợ bình quân | Điểm bình quân |
|---|---:|---:|---:|
| 1 | 1–31.167 | 30.012,76 | 708,4 |
| 2 | 31.170–37.558 | 49.619,15 | 709,2 |
| 3 | 37.568–44.831 | 59.656,48 | 712,5 |
| 4 | 44.838–57.166 | 74.297,29 | 708,2 |
| 5 | 57.185–307.018 | 104.962,79 | 710,4 |

Nợ bình quân nhóm cao nhất gấp khoảng 3,5 lần nhóm thấp nhất. Điểm trung bình giữa các nhóm chênh tối đa 4,3 điểm. Khi đánh giá khách hàng thu nhập cao, cần xét nghĩa vụ tài chính và lịch sử trả nợ riêng. Không suy ra tài sản ròng hoặc khả năng trả nợ từ mức thu nhập.

### E04 · Cần 61,72% khách có chi để đạt 80% tổng giá trị

Xếp 303 người theo tổng chi giảm dần. Đối chiếu thêm trên CSV cho thấy 61 người đứng đầu (khoảng 20% mẫu) đóng góp 39,29%. Tại hạng 186, tỷ trọng lũy kế là 79,86%. Đến hạng 187, tỷ trọng đạt 80,09%. Mẫu này không tuân theo tỷ lệ 80/20. Kiểm tra Q6 để xem nhóm dẫn đầu có ổn định qua từng tháng hay thay đổi.

## 3. Hiệu quả thẻ và ngành hàng · E05–E06

### E05 · Debit dẫn tần suất, Credit dẫn giá trị trên thẻ có chi

| Loại | Danh mục | Thẻ có chi | Lượt chi | Lượt/thẻ có chi | Tổng chi | Chi/thẻ có chi |
|---|---:|---:|---:|---:|---:|---:|
| Debit | 3.511 | 524 | 92.930 | 177,35 | 4.357.220,36 | 8.315,31 |
| Credit | 2.057 | 297 | 44.706 | 150,53 | 2.942.676,49 | 9.908,00 |
| Debit (Prepaid) | 578 | 75 | 8.656 | 115,41 | 233.990,70 | 3.119,88 |

Bình quân mỗi thẻ Credit có chi cao hơn Debit 19,15%. Trước khi đề xuất ưu đãi, so sánh trên cùng nhóm khách dùng cả hai loại và kiểm tra ảnh hưởng của chuyển tiền. Chưa có cơ sở đề nghị tăng hạn mức chỉ từ chênh lệch này.

### E06 · Mười MCC lớn nhất chiếm 57,56% tổng chi

| MCC | Ngành | Giá trị | Tỷ trọng toàn bộ 109 MCC |
|---|---|---:|---:|
| 5541 | Service Stations | 632.671,41 | 8,40% |
| 4829 | Money Transfer | 575.740,00 | 7,64% |
| 5411 | Grocery Stores, Supermarkets | 490.558,89 | 6,51% |
| 5499 | Miscellaneous Food Stores | 467.511,21 | 6,21% |
| 5300 | Wholesale Clubs | 456.922,65 | 6,06% |

Top 10 đạt 4.336.693,27. Năm nhóm dẫn đầu không ghi nhận chi qua kênh Online trong mẫu. Riêng viễn thông (4814), Online đạt 153.679,42 trên 306.548,33, xấp xỉ một nửa. Cần chọn kênh ưu đãi theo ngành. Tách riêng chuyển tiền còn 6.958.147,55, vẫn cần rà các MCC tài chính khác trước khi gọi toàn bộ phần còn lại là mua sắm.

## 4. Sử dụng thẻ và mức độ gắn bó · E07–E08

### E07 · Số thẻ sở hữu và sử dụng có khoảng cách

| Thẻ sở hữu | Hồ sơ | Người có log | Thẻ có chi bình quân trong nhóm có log | Tỷ lệ thẻ có chi |
|---:|---:|---:|---:|---:|
| 1 | 416 | 20 | 1,00 | 100% |
| 2 | 388 | 33 | 1,67 | 83,33% |
| 3 | 449 | 87 | 2,17 | 72,41% |
| 4 | 376 | 79 | 3,27 | 81,65% |
| 5 | 206 | 45 | 3,82 | 76,44% |
| 6 | 105 | 25 | 5,04 | 84,00% |
| 7 | 40 | 10 | 5,50 | 78,57% |
| 8 | 17 | 4 | 5,25 | 65,63% |
| 9 | 3 | 0 | — | — |

Tỷ lệ dao động giữa các nhóm. Nhóm tám thẻ chỉ có bốn người được quan sát, nhóm chín thẻ không có lịch sử để đo. Khi rà soát Q9, tách thẻ vắng log nhưng chủ vẫn dùng thẻ khác khỏi trường hợp cả chủ và thẻ đều vắng. Chưa đủ lịch sử vòng đời để xác nhận thẻ chưa từng được dùng.

### E08 · Đa số khách trong mẫu có chi gần ngày chốt

| Chỉ số trên 303 khách có chi | P50 | P90 |
|---|---:|---:|
| Số ngày từ lần chi cuối đến 31/10/2024 | 1 | 6 |
| Số lượt chi trong 34 tháng | 435 | 786 |
| Tổng chi trong 34 tháng | 20.793,42 | 42.476,21 |

Ít nhất 90% khách có lần chi cuối cách ngày chốt tối đa sáu ngày. Các phân vị được tính độc lập bằng PERCENTILE_DISC. Ba giá trị P50 có thể thuộc những khách khác nhau. Q12 cần tách khoảng nghỉ giữa hai giao dịch khỏi thời gian vắng đến ngày chốt. Kiểm tra khả năng quay lại trước khi quyết định ngưỡng giữ chân.

## 5. Sức khỏe tài chính và trải nghiệm · E09–E10

### E09 · Nhóm Fair có tỷ số nợ trên thu nhập năm cao nhất

| Điểm tín dụng | Hồ sơ | Thu nhập năm bình quân | Tỷ số nợ bình quân | P50 tỷ số nợ |
|---|---:|---:|---:|---:|
| Poor | 81 | 46.247,28 | 159,15% | 153,63% |
| Fair | 348 | 45.742,97 | 166,79% | 166,29% |
| Good | 931 | 45.601,86 | 131,82% | 133,15% |
| Very Good | 474 | 45.795,22 | 129,64% | 130,21% |
| Excellent | 166 | 45.812,70 | 127,86% | 136,95% |

Tính tổng nợ chia thu nhập năm theo từng khách rồi lấy trung bình hoặc P50. P50 của Excellent cao hơn Very Good dù trung bình thấp hơn. Cần xem phân bố trước khi xếp thứ tự rủi ro. Thiếu nghĩa vụ trả nợ tháng, lịch sử quá hạn và kết quả trả nợ. Không áp ngưỡng DTI tháng 40%.

### E10 · Kênh có tỷ lệ lỗi cao nhất và kênh có nhiều lượt lỗi nhất

| Kênh / thẻ | Lượt thử | Lượt lỗi | Tỷ lệ lỗi | Bad PIN | Tỷ lệ PIN |
|---|---:|---:|---:|---:|---:|
| Online Debit | 11.130 | 290 | 2,606% | 0 | 0% |
| Online Credit | 5.321 | 129 | 2,424% | 0 | 0% |
| Online Prepaid | 1.332 | 26 | 1,952% | 0 | 0% |
| Swipe Prepaid | 1.586 | 30 | 1,892% | 10 | 0,631% |
| Swipe Debit | 16.935 | 302 | 1,783% | 89 | 0,526% |
| Chip Debit | 71.962 | 1.213 | 1,686% | 264 | 0,367% |
| Swipe Credit | 8.806 | 143 | 1,624% | 3 | 0,034% |
| Chip Credit | 33.945 | 524 | 1,544% | 10 | 0,029% |
| Chip Prepaid | 6.207 | 81 | 1,305% | 19 | 0,306% |

- **Online Debit** có tỷ lệ lỗi chung cao nhất. Không có Bad PIN trong 290 lượt lỗi này. Phân rã mã lỗi trước khi chọn biện pháp.
- **Chip Debit** chiếm 66,84% lượt Bad PIN. Ưu tiên khoanh vùng merchant, thiết bị và thời gian có nhiều lượt lỗi.
- **Swipe Prepaid** có tỷ lệ PIN cao nhất nhưng số lượt nhỏ. So với Swipe Debit theo từng tháng để kiểm tra tính ổn định.

Mẫu số là mọi lượt thử trong nhóm. Chưa có cờ yêu cầu PIN. Một người có thể gặp nhiều lỗi nên số lượt khác với số người. Chưa xác định nguyên nhân kỹ thuật hoặc số tiền mất do lỗi.

## Ưu tiên kiểm chứng ở Phase 07

| Đội phụ trách | Câu hỏi tiếp theo | Đầu ra mong đợi |
|---|---|---|
| Marketing | Ngành nào làm giảm 4.293,62 ngoài chuyển tiền? Nhóm chi cao có ổn định? | Chênh lệch từng MCC cùng kỳ, danh sách theo tháng và lũy kế Q6, Q11 |
| Thẻ | Khách ngừng dùng một thẻ hay giảm chi trên tất cả thẻ? | Q4 về thương hiệu, Q9 về độ phủ và Q12 về khoảng nghỉ |
| Rủi ro | Mức chi Credit so với hạn mức, điểm tín dụng và các giao dịch bất thường liên hệ thế nào? | Q8, Q14 và danh sách cần rà soát Q10, Q13. Chưa có nhãn xác nhận gian lận |
| Vận hành | Có merchant nào lỗi PIN cao kéo dài khi so cùng kênh và loại thẻ? | So số thẻ bị ảnh hưởng, tỷ lệ tái lỗi và giao dịch sau lỗi trước khi thử hỗ trợ |

## Nguồn và điều kiện sử dụng

[SQL E01–E10](../SQL/04_exploratory_analysis/02_eda_e01_e10.sql) · [Bảng kết quả đầy đủ](06_eda_e01_e10.md) · [59 kiểm tra chất lượng](05_4_final_validation_results.csv) · [Từ điển dữ liệu](05_data_dictionary.csv)

E01 và E10 đã được người thực hiện xác nhận khớp trên pgAdmin. E02–E09 dùng kết quả PostgreSQL 18 trên bản sao đã chuẩn hóa. Các phép tính bổ sung về chi bình quân ngày, chuyển tiền cùng kỳ, tỷ lệ lũy kế và tổng Top 10 được đối chiếu từ CSV dự án. Chưa truy vấn lại database chính trong lần tổng hợp này.

Giữ các lượt sau tháng hết hạn đã ghi nhận theo quy ước của dự án. Có 106.870 lượt thuộc nhóm này. Cần xác minh việc gia hạn hoặc thay thẻ trước khi dùng ngày hết hạn để đánh giá hiệu lực. Không công bố thông tin định danh khách hàng.
