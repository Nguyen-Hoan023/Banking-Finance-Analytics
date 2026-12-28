# Aurora Bank | Kế hoạch báo cáo và bàn giao

**Trạng thái** — Dự thảo để duyệt trước khi viết báo cáo. Phạm vi dữ liệu 01/01/2022–31/10/2024, USD. Kế thừa M8–M9 trong [kế hoạch gốc](../KE_HOACH_AURORA_BANK.md), cập nhật theo E01–E10, A01–A09 và 4 trang Power BI đã chốt. Số thứ tự 11–13 dưới đây là thứ tự công việc, không yêu cầu đổi tên các thư mục hiện có.

## 1. Kết quả cần bàn giao

| Người đọc | Sản phẩm đề xuất | Sau khi đọc có thể làm gì? |
|---|---|---|
| Ban điều hành | Báo cáo PDF 10 trang, có bản DOCX để cập nhật | Chọn ưu tiên tăng trưởng, thử nghiệm giảm lỗi và phạm vi rà soát rủi ro |
| Marketing, Thẻ, Vận hành, Rủi ro | PBIX nội bộ và hướng dẫn một trang trong tài liệu bàn giao | Lọc phân khúc, truy nguyên lỗi, hiểu phạm vi từng chỉ số |
| Analyst tiếp quản | Hướng dẫn tái lập, bảng đối chiếu S01–S10 và kết quả kiểm thử | Chạy lại phân tích, đối chiếu số, nhận biết giới hạn |
| Người xem portfolio | README ở thư mục gốc và ảnh đã kiểm tra | Hiểu bài toán, vai trò, phát hiện và phương pháp trong vài phút |

## 2. Bước 11 — Chốt bằng chứng trước khi viết

Nguồn chính gồm [đề bài](../Docs/Đề%20bài.docx), [Data Quality](04_7_data_quality_report.md), [Cleaning](05_tong_ket_cleaning.md), [EDA](06_eda_report.md), [Ad Hoc](07_ad_hoc_report.md), [Star Schema](08_star_schema_design.md), [KPI](09_2_kpi_dictionary.md), [DAX](09_3_dax_catalog.md) và [kế hoạch dashboard](09_dashboard_plan.md). Dùng PBIX bản chốt để lấy hình thực tế. HTML và PDF V2 trong thư mục thiết kế là mẫu tham chiếu.

Mỗi câu chiến lược cần một dòng trong bảng đối chiếu gồm câu hỏi, kết luận, phạm vi, chỉ số, nguồn truy vấn hoặc visual, giới hạn và việc tiếp theo.

| Câu | Bằng chứng và việc cần chốt | Trang báo cáo |
|---|---|---|
| S01 Chân dung VIP và thế hệ | Tách 200 hồ sơ thu nhập cao và 23 ứng viên. Đối chiếu tuổi, giới tính trong từng nhóm. 236 hồ sơ sinh từ 1997 thiếu log, không dùng tuổi hiện tại để thay thế năm sinh. | 4 |
| S02 MCC và lỗi | A03 cho biết nhóm chi lớn. Dùng A01 và dữ liệu giao dịch để so tỷ lệ lỗi trên lượt thử theo MCC, số lượt và kênh. Ghi rõ nếu chưa xác minh nguyên nhân. | 3, 7 |
| S03 Debit và Credit | Dùng E05 và chế độ Hiệu quả thẻ. Kiểm tra quy tắc, số chủ thẻ điểm tốt ít dùng Credit và số có đủ lịch sử trước khi đề xuất tiếp cận. | 5 |
| S04 Địa lý | Dùng Top 5 bang tại điểm bán. Chỉ mô tả bang merchant của giao dịch trực tiếp có mã bang hợp lệ. Chưa có GPS giao dịch. | 3 |
| S05 VIP Care | Đối chiếu thu nhập Top 10%, lịch sử 12 tháng và ngưỡng 9/12. Chỉ dùng danh sách có mã trong môi trường được phép. | 4, 10 |
| S06 Nợ và thu nhập | Dùng dư nợ / thu nhập năm và ma trận điểm tín dụng. Không áp ngưỡng DTI 40% cho chỉ số này. Cần nghĩa vụ trả nợ tháng để tính DTI chuẩn. | 8 |
| S07 Cảnh báo | A06 theo khách–ngày, A09 theo lượt chi. Không cộng hai tập khác đơn vị. Thiếu nhãn xác minh và GPS. | 9 |
| S08 Lỗi | A01 và E10. Đối chiếu số lỗi và tỷ lệ trên 1.000 lượt theo kênh × loại thẻ. | 7 |
| S09 Sử dụng hạn mức | A05 và Matrix Credit 30 ngày. Chỉ mô tả chi/hạn mức. Cần dư nợ sao kê, ngày đến hạn và thanh toán để xác định quá hạn. | 8 |
| S10 Chính sách hạn mức | Viết quy trình rà soát có điều kiện. Cần lịch sử thu nhập, tất toán và gia hạn trước khi chọn người tăng hạn mức. | 8, 10 |

**Các phép đối chiếu bắt buộc**

- Toàn kỳ có 157.224 lượt thử. Chi dương lấy 146.292 lượt dương không ghi lỗi. Tổng chi 7.533.887,55 − hoàn 827.183,00 = ròng 6.706.704,55 USD. Chi tiêu là đại diện hoạt động dùng thẻ, chưa đo doanh thu phí hay lợi nhuận.
- So tháng 1–10/2024 với cùng kỳ 2023. Ngoài chuyển tiền −4.293,62 + chuyển tiền 3.720,00 = tổng chi −573,62 USD. Hoàn tiền giảm 1.243,00 nên chi ròng tăng 669,38 USD.
- A05 xét 1.313 chủ Credit, 1.301 người có hạn mức dương. Dashboard lấy 179 người có cả chi dương và hạn mức dương trong số 181 người có chi để tính trung vị 1,96%. Kỳ 02–31/10/2024. Không so trực tiếp hai phân phối.
- Tách mốc VIP 11/2023–10/2024 và đóng góp A07 trong 11/2022–10/2024. Chi tích lũy là dữ liệu nền cho LTV. Không có bằng chứng về lợi nhuận trọn đời.

## 3. Bước 12 — Final Business Report

**Khổ đề xuất** — 10 trang ngang, một trang đầu vừa giới thiệu vừa tóm tắt quyết định. Mỗi trang phân tích có tiêu đề kết luận, một biểu đồ chính, tối đa một bảng nhỏ, một câu đề xuất và dòng nguồn ghi kỳ, đơn vị, mẫu số. Dùng xanh navy, xanh ngọc và cam như V2. Dùng nhãn chữ cùng màu để người đọc bản in vẫn hiểu. Không thu nhỏ cả dashboard vào từng trang.

| Trang | Tiêu đề dự kiến và số chính | Hình và quyết định cần hỗ trợ |
|---|---|---|
| 1 | Chi tiêu đi ngang, cần ưu tiên khách đang giảm tần suất và lỗi PIN | Ba ô quyết định về tăng trưởng, trải nghiệm và rủi ro. Nêu phạm vi 303/2.000 khách có log ngay đầu trang. |
| 2 | Quan sát được hành vi trên 15,15% hồ sơ và 14,58% thẻ | Hai thanh độ phủ 303/2.000 và 896/6.146. Nêu 106.870 lượt sau tháng hết hạn ghi nhận. Xác minh lịch sử thay thẻ trước quyết định. |
| 3 | Chuyển tiền tăng đã bù phần lớn mức giảm ở các ngành khác | Đường 10 tháng và bảng phân rã thay đổi. 43.157 → 42.905 lượt, 51,37 → 51,66 USD/lượt. Top 10 MCC chiếm 57,56% toàn kỳ. Phân biệt trạm xăng dẫn giá trị, siêu thị dẫn lượt trong Top 10. |
| 4 | Chỉ 23/200 hồ sơ thu nhập cao có đủ bằng chứng cho thử nghiệm VIP | Bảng 200 → 23 → 23 → 23. Cả 23 khách đều có chi đủ 12 tháng, nên ngưỡng 9 tháng chưa giúp phân tách thêm. Đặt cạnh tỷ trọng MCC của VIP và toàn mẫu. |
| 5 | Debit được dùng thường xuyên hơn, Credit có giá trị cao hơn trên mỗi thẻ có chi | Hai biểu đồ từ chế độ Hiệu quả thẻ. Debit 177,35 lượt và 8.315,31 USD, Credit 150,53 lượt và 9.908 USD. Đề xuất kiểm tra nhu cầu theo loại thẻ. |
| 6 | Thiếu log và gián đoạn sử dụng cần hai cách xử lý | A04 tách 5.250 thẻ thành 5.006 và 244. A08 có 14/303 khách từng nghỉ trên 30 ngày, cả 14 đều có lượt thử tháng cuối. Chưa đủ căn cứ đóng thẻ hoặc xác nhận churn. |
| 7 | Chip Debit chiếm 264/395 lượt sai PIN | 2.738 lượt lỗi và 2.756 lần xuất hiện mã. 395 lượt sai PIN ảnh hưởng 198 khách. Bảng kênh × loại thẻ với mẫu số. Swipe Prepaid chỉ có 10 lỗi PIN. |
| 8 | 136 hồ sơ cần rà soát trước quyết định tín dụng | Ma trận Poor–Q4 27 và Fair–Q4 109. Kèm bảng Credit 30 ngày và giới hạn về thời điểm hết hạn. Không tự động đề xuất tăng hoặc giảm hạn mức. |
| 9 | Cần xác minh tín hiệu địa lý và số tiền theo hai quy trình | 32 cặp khách–ngày thuộc 31 khách. 7.314 lượt vượt P95, chiếm 15,03% giá trị chi dương. Không diễn giải 5% vượt ngưỡng thành tỷ lệ gian lận. |
| 10 | Năm thử nghiệm cần quyết định và kế hoạch theo dõi | Bảng hành động dưới đây, người phụ trách đề xuất, dữ liệu cần có, thời điểm đánh giá. |

**Ghi chú cho người viết** — A02 cung cấp 6 khách xuất hiện trong cả hai bảng Top 10 tháng và 24 tháng. A07 cho thấy Top 10 chiếm 10,81% trong 24 tháng. Dùng hai kết quả làm đối chiếu ở trang 4, không quy đồng với 23 ứng viên VIP. Đặt truy vấn chi tiết trong tài liệu kỹ thuật.

### Đề xuất hành động cho trang 10

| Thử nghiệm | Đơn vị đề xuất | Đối tượng và can thiệp | Chỉ số quyết định |
|---|---|---|---|
| PIN 1 | Vận hành thẻ | Hướng dẫn qua kênh chính thức sau lần sai đầu tiên | Tỷ lệ khách tái lỗi trong 24 giờ trên số khách sai lần đầu đủ thời gian quan sát |
| PIN 2 | Đội điểm bán | Rà soát điểm bán có lỗi kéo dài, ưu tiên Chip Debit và so cùng loại thẻ, kênh | Lượt sai PIN/1.000 lượt thử so với điểm bán tương đồng |
| PIN 3 | Hỗ trợ khách hàng | Hỗ trợ đặt lại PIN qua kênh xác thực khi tái lỗi nhiều ngày | Tái lỗi 30 ngày và tỷ lệ có lượt không ghi lỗi sau hỗ trợ |
| VIP 1 | CRM | Liên hệ khi tần suất giảm so với lịch sử cá nhân | Tỷ lệ có chi dương không lỗi trong ngày 61–90 sau tiếp cận, so với nhóm đối chứng |
| VIP 2 | Marketing | Thử ưu đãi theo MCC dùng lặp lại, tách chuyển tiền | Chi ròng tăng thêm so với đối chứng, chi phí trên mỗi khách giữ thêm được |

Các cửa sổ đo là đề xuất. Chốt điều kiện đủ lịch sử, nhóm so sánh và ngân sách trước khi thử. Với 23 ứng viên, ưu tiên thử quy mô nhỏ và mô tả kết quả. Chưa có dữ liệu chiến dịch để khẳng định hiệu quả. Nếu không có thêm khách giữ được, báo riêng chi phí và không tính chi phí trên mỗi khách tăng thêm.

## 4. Bước 13 — Project Documentation & Delivery

| Thứ tự | Thực hiện | Tiêu chí hoàn thành |
|---|---|---|
| 13.1 | Ghi nhật ký nghiệm thu cho bản PBIX cuối, gồm kiểm tra, kỳ vọng, kết quả, phần chưa thử. | Ghi 59/59 kiểm tra dữ liệu, 38/38 model theo xác nhận triển khai, 166/166 kiểm tra DAX. Không cộng thêm bộ 154 đã trùng. Kiểm thử chức năng có kết quả riêng. |
| 13.2 | Kiểm tra nốt bộ lọc, chuyển chế độ, Drill-through và Back, vào lại trang 03 bằng tab, Reset, tooltip và PDF. | Có kết quả cho toàn kỳ, 10T 2024, phân khúc nhỏ, nhóm không có log và MCC 5541. Kiểm tra 17.055 lượt thử, 317 lỗi và 39 Bad PIN khi chỉ lọc Trạm xăng. |
| 13.3 | Rà soát bảo mật từng sản phẩm. | Kiểm tra khả năng lọc một hồ sơ ở trang 04. Che mã khách A07 và dữ liệu cá nhân trong ảnh. Bản công khai không kèm dữ liệu gốc, PBIX hay danh sách chi tiết nếu chưa có quyền. |
| 13.4 | Đồng bộ kế hoạch 0.5 và tài liệu 08–09. | Nêu 9 Ad Hoc, 4 trang, 2 chế độ phụ, DAX chú thích mới và hai trường Drill-through. Sửa 5 tham chiếu cũ đến 08_check_model.dax và Aurora_V2.html. Đánh dấu tài liệu lịch sử thay vì xóa dấu vết quyết định. |
| 13.5 | Viết hướng dẫn tái lập trong Documentation. | Chỉ rõ phiên bản công cụ, 4 CSV gốc, thứ tự script và điều kiện chạy. Tách script xem thử, tùy chọn, xử lý tại chỗ và kiểm tra. Thử trên DB riêng khi được phép, không chạy lại phần biến đổi trên DB đã làm sạch. |
| 13.6 | Chụp và rà hình thực tế, viết README, hoàn thiện PDF. | Đủ bốn trang và hai chế độ phụ. Chú thích trạng thái bộ lọc, không để slicer che KPI khi chụp. Đọc được ở 100%, liên kết tương đối mở đúng và số khớp giữa PDF, README, PBIX. |

**Thứ tự tái lập cần mô tả** — SQL/01_database_setup → 02_data_profiling → 03_data_cleaning → 04_exploratory_analysis → 05_ad_hoc → 06_data_modeling → PowerBI/08_Data_Modeling → 09_KPI → 11_Validation. Không chạy tất cả file theo thứ tự tên một cách máy móc. Phân biệt mở PBIX có dữ liệu nhập sẵn và làm mới từ PostgreSQL. Giữ một bản PBIX chính thức.

## 5. Bố cục README.md đề xuất

### Phần đầu màn hình

> **Aurora Bank | Phân tích chi tiêu thẻ, khách hàng và rủi ro**  
> PostgreSQL · SQL · Power BI · DAX · Python đối soát  
> 01/2022–10/2024 · 2.000 hồ sơ · 157.224 lượt thử · 303 khách có log  
>
> Trong 10 tháng đầu năm 2024, khách hàng thực hiện ít hơn 252 lượt chi so với cùng kỳ. Giá trị mỗi lượt tăng gần đủ bù phần giảm này. Sau khi loại chuyển tiền, tổng chi giảm 4.293,62 USD. Dự án xem xét nhóm khách cần chăm sóc, nơi nên giảm lỗi PIN và những giao dịch cần xác minh.
>
> **Báo cáo điều hành** · **Dashboard** · **SQL** · **Cách chạy lại**  
> [Ảnh Overview từ PBIX, toàn chiều rộng, ghi rõ hai kỳ phân tích]

### Thứ tự các phần tiếp theo

| Mục | Cách trình bày |
|---|---|
| 1. Bài toán và vai trò | 3 câu hỏi ra quyết định. Tóm tắt phần việc thực hiện từ dữ liệu thô đến kiểm tra báo cáo. |
| 2. Kết quả chính | Bảng bốn dòng Phát hiện / Bằng chứng / Hành động. Dùng tăng trưởng, 23 ứng viên, 264 lỗi Chip Debit, 136 hồ sơ rà soát. |
| 3. Dashboard | Overview đã ở đầu. Ba ảnh tiếp theo theo thứ tự Khách hàng → Thẻ → Rủi ro, mỗi ảnh một câu hỏi và kết luận. Đặt hai chế độ Hiệu quả thẻ và Tín dụng trong mục mở rộng. |
| 4. Dữ liệu và phương pháp | Một bảng bốn nguồn, sơ đồ sao, độ phủ 15,15% khách và 14,58% thẻ. Nêu cách xử lý tiền âm, đa lỗi và hạn thẻ. |
| 5. SQL và phân tích | Liên kết EDA, Ad Hoc và 3 ví dụ A04, A08, A09. Dùng đoạn SQL ngắn có chú thích nếu cần. Không chép 9 truy vấn vào README. |
| 6. Kiểm thử và giới hạn | Tách kiểm tra dữ liệu, DAX và tương tác. Công bố phạm vi dữ liệu, giới hạn suy luận và phần chưa xác minh. |
| 7. Hướng dẫn chạy | Điều kiện cài đặt, cây thư mục rút gọn, liên kết hướng dẫn chi tiết và từ điển KPI. |

Ưu tiên Markdown đơn giản, ảnh có mô tả thay thế, liên kết tương đối. Bản public chỉ liên kết tài liệu đã được phép công bố. Không gắn đường dẫn ổ D, không sử dụng ảnh V2 thay kết quả thực tế. Không đưa tuyên bố tiết kiệm chi phí, tăng doanh thu hay giảm gian lận khi chưa có đo lường.

## 6. Mốc duyệt

1. Chốt bảng S01–S10 và các giới hạn. Xác minh các điểm còn mở ở S01–S03.
2. Duyệt bản tóm tắt điều hành và bảng năm thử nghiệm trước khi dàn trang.
3. Nghiệm thu PDF và ảnh bằng số liệu bản chốt. Ghi phần chưa kiểm tra vào nhật ký.
4. Hoàn thiện README, kiểm tra đường dẫn và tách phạm vi chia sẻ nội bộ/công khai.
