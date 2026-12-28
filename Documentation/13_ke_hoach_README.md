# Aurora Bank Analytics | Kế hoạch triển khai README trên GitHub

Đây là bản thiết kế nội dung để duyệt trước khi viết `README.md` ở thư mục gốc. README giúp người đọc hiểu kết quả, xem báo cáo và lần lại bằng chứng. PDF dành cho quyết định kinh doanh. Tài liệu kỹ thuật dành cho người chạy lại dự án.

## 1. Học gì từ dự án FMCG?

[README FMCG tham khảo](https://github.com/Nguyen-Hoan023/Global-FMCG-Retail-Chain-Analytics/blob/main/README.md) có 9 mục chính. Mạch đọc đi từ kết luận đến phương pháp, kết quả truy vấn, dashboard, quyết định và cách chạy lại.

| Cách trình bày của FMCG | Giá trị | Điều chỉnh cho Aurora |
|---|---|---|
| Mở đầu bằng kỳ dữ liệu và tóm tắt | Người đọc nhận biết tháng cuối chưa đủ trước khi xem tăng trưởng | Phân biệt 34 tháng dữ liệu với hai kỳ 10 tháng so sánh. Đặt độ phủ khách ngay đầu trang |
| Đặt câu hỏi theo chủ đề kinh doanh | Giải thích lý do phân tích | Chọn bốn quyết định của lãnh đạo, Marketing, vận hành thẻ và Risk |
| Sơ đồ luồng dữ liệu, bảng làm sạch, đối chiếu và công thức tiền | Giúp kiểm tra cách tạo chỉ số | Mô tả đúng quy trình PostgreSQL. Tách lượt thử, chi dương, hoàn tiền và chi ròng |
| Ảnh mô hình kèm ý nghĩa từng dòng dữ liệu | Giúp phát hiện đếm trùng | Nêu rõ khách trong danh mục và khách có log. Đếm khách từ đúng bảng |
| Tám câu phân tích có liên kết CSV riêng | Dễ kiểm chứng nhưng cuộn lâu trước khi đến ảnh đầu tiên của dashboard | Đưa Overview lên đầu. Gom A01–A09 thành bốn nhóm, dẫn tới phân tích tổng hợp đã kiểm tra bảo mật |
| Bốn ảnh Power BI kèm chỉ số và cách dùng | Gắn biểu đồ với quyết định | Giữ bốn ảnh, mỗi ảnh một lần. Nêu một thao tác tương tác và một giới hạn mỗi trang |
| Bảng quyết định và điều kiện triển khai | Thể hiện tư duy nghiệp vụ | Bổ sung người phụ trách, chỉ số đánh giá và dữ liệu còn thiếu |
| Thư mục và liên kết chạy lại ở cuối | Dễ tiếp quản | Tách cách xem nhanh khỏi cách tái lập. Nêu rõ điều kiện truy cập nguồn |

## 2. Bố cục cuộn từ trên xuống

### Mẫu phần mở đầu

> **Aurora Bank Analytics | Tăng trưởng chi tiêu thẻ và quản trị rủi ro**
>
> Trong 10 tháng đầu năm 2024, tổng chi dương không ghi lỗi giảm 573,62 USD so với cùng kỳ. Chi ngoài chuyển tiền giảm 4.293,62 USD, trong khi chuyển tiền tăng 3.720 USD. Ngân hàng cần xem riêng hai dòng tiền khi đánh giá sức mua.
>
> **Phạm vi** · 01/2022–10/2024 · 157.224 lượt thử · 303/2.000 khách có log · 896/6.146 thẻ có log.
>
> **Xem nhanh** · Dashboard · Phân tích SQL · Mô hình · Cách chạy lại
>
> [Ảnh Overview thực tế, kèm kỳ lọc hiển thị trong ảnh]

Nếu ảnh đang hiển thị toàn kỳ, ghi riêng kỳ của số so sánh hoặc chụp lại đúng bộ lọc. Chỉ tạo liên kết PDF khi đã có bản được duyệt.

### Nội dung từng mục

| Thứ tự | Nội dung cần viết | Hình thức và giới hạn |
|---|---|---|
| 01. Tóm tắt điều hành | Mở đầu như trên. Thêm hai ý về trải nghiệm PIN và nhóm cần rà soát tín dụng | Một đoạn, hai gạch đầu dòng, một ảnh Overview |
| 02. Bài toán | Chi thay đổi vì số lượt hay giá trị mỗi lượt? Giữ chân nhóm nào? Khâu nào gây trở ngại? Tín hiệu nào cần điều tra? | Bốn câu hỏi gắn với người ra quyết định |
| 03. Dữ liệu và quy ước | Bốn CSV, số dòng, đơn vị quan sát, thời gian, cách tính tiền, giới hạn độ phủ | Một bảng ngắn và ba công thức. Dẫn tới từ điển KPI |
| 04. Phân tích chuyên sâu | Chọn kết quả A01–A09 theo bảng bên dưới. Dùng EDA làm mốc so sánh | Bốn đoạn, mỗi đoạn một kết luận và một liên kết bằng chứng. Không dán mã SQL dài |
| 05. Khám phá Power BI | Dẫn về ảnh Overview đầu trang, tiếp theo là ba ảnh còn lại. Ghi đúng tên tab PBIX | Mỗi trang có câu hỏi, 2–3 KPI, thao tác và cách hiểu |
| 06. Hành động đề xuất | Ba thử nghiệm PIN và hai thử nghiệm giữ chân. Tách riêng điều kiện rà soát rủi ro | Bảng hành động, nhóm phụ trách, KPI, điều kiện |
| 07. Quy trình và chất lượng | Luồng dữ liệu, bốn quyết định xử lý quan trọng, bằng chứng kiểm thử và giới hạn còn mở | Sơ đồ chữ và bảng ngắn |
| 08. Star Schema | Ảnh mô hình, ý nghĩa một dòng của fact và từng dim, quan hệ lọc | Một ảnh, năm dòng mô tả |
| 09. Tài liệu và tái lập | Thư mục thật, điều kiện truy cập, thứ tự chạy, mốc đối chiếu | Danh sách có liên kết. Đưa hướng dẫn dài vào tài liệu riêng |

Mục tiêu biên tập khoảng 1.200–1.600 từ tiếng Việt. Dùng tiêu đề Markdown, ảnh toàn chiều rộng và chữ đậm cho kết quả chính. Giữ bảng tối đa bốn cột. Dùng phần thu gọn cho kiểm tra kỹ thuật dài. Không dùng ảnh mẫu V2 thay cho ảnh PBIX.

## 3. Chọn bằng chứng cho phần nghiệp vụ

| Câu hỏi | Nguồn | Cách viết |
|---|---|---|
| Ai đóng góp và chi vào đâu? | A02, A03, A07 | Đặt Top 10 tháng cạnh chi tích lũy và MCC. Ghi tháng, phạm vi và quy tắc chuyển tiền. Chi tích lũy chưa phải LTV |
| Thẻ nào cần rà soát hoạt động? | A04, A08 | Tách 5.250 thẻ thiếu log khỏi nhóm 14 khách có khoảng nghỉ trên 30 ngày giữa hai lượt. Kiểm tra lịch sử khác trước khi đề xuất đóng thẻ |
| Trở ngại nào đáng ưu tiên? | A01 và E10 | 2.738/157.224 lượt có lỗi, khoảng 1,74%. Có 2.756 mã vì một lượt có thể có nhiều lỗi. 264/395 lượt Bad PIN thuộc Chip Debit. Cần tỷ lệ theo lượt thử từng kênh để xếp rủi ro |
| Hồ sơ và giao dịch nào cần xem lại? | A05, A06, A09 | Tách chi/hạn mức, giao dịch nhiều bang và vượt P95 theo MCC. Mỗi chỉ báo có đơn vị riêng. Chưa có nhãn vỡ nợ hay gian lận |

### Bốn trang Power BI

| Trang | Điểm cần minh họa | Kiểm tra trước khi chụp |
|---|---|---|
| 01 Overview | 43.157 → 42.905 lượt chi, USD/lượt từ 51,37 lên 51,66. Dùng tổng chính xác để so sánh | Hai kỳ cùng 10 tháng, có số cùng kỳ. Thử drill-through MCC và quay về |
| 02 Marketing & Customer | 23 ứng viên trong 200 hồ sơ thu nhập cao theo điều kiện hoạt động. Thu nhập là tiêu chí sàng lọc, chưa đo tài sản | Xác nhận điều kiện 9/12 tháng và phạm vi bộ lọc. Không hiện ID cá nhân |
| 03 Giao dịch và thẻ | Lượt lỗi, Bad PIN, tần suất và chi theo thẻ | Kiểm tra chế độ Hiệu quả thẻ, slicer không che số và không còn lọc MCC ngoài ý muốn |
| 04 Rủi ro | Ma trận điểm tín dụng × nợ/thu nhập năm. 136 hồ sơ Poor/Fair thuộc Q4 cần xem xét | Kiểm tra chế độ Tín dụng. Phân biệt 1.301 chủ thẻ có hạn mức dương với 179 người còn có chi trong 02–31/10/2024 |

### Quy ước phải xuất hiện cạnh số

- Chi dương không ghi lỗi toàn kỳ **7.533.887,55 USD**. Khoản âm không ghi lỗi **−827.183,00 USD**. Chi ròng bằng tổng hai giá trị có dấu, **6.706.704,55 USD**. Chi tiêu thẻ không đo doanh thu ngân hàng.
- Nợ trên thu nhập năm dùng tổng nợ hiện có. Muốn đánh giá nghĩa vụ trả nợ tháng cần thêm lịch thanh toán.
- Mỗi khuyến nghị ghi rõ đây là thử nghiệm. Đối chiếu [trang 10 trong kế hoạch bàn giao](KE_HOACH_BAO_CAO_VA_BAN_GIAO.md) để giữ thống nhất giữa PDF và README.

## 4. Phần kỹ thuật và tài liệu nguồn

Luồng thực hiện dự kiến trình bày trong README

~~~text
4 CSV → PostgreSQL → Profiling → Làm sạch trực tiếp trên bảng → Đối chiếu
                      → EDA và Ad Hoc SQL → 5 view → Power BI và DAX → QA
~~~

Giải thích cách xử lý 45 vĩ độ thiếu sau chuyển đổi, 109 MCC có 108 mô tả, giao dịch đa lỗi và 106.870 lượt sau tháng hết hạn ghi trên danh mục. Giữ cờ để phân tích, không suy diễn toàn bộ là giao dịch trái phép.

Fact có một dòng mỗi lượt thử. Bốn chiều là ngày, khách, thẻ và MCC. Minh họa vì sao bảng khách có 2.000 hồ sơ trong khi fact chỉ có 303 khách. Lấy tên cột quan hệ từ mô hình thực tế.

| Nội dung cần kiểm chứng | Nguồn nội bộ để biên tập |
|---|---|
| Mục tiêu, dữ liệu và xử lý | [Bối cảnh](01_business_understanding.md) · [Chất lượng](04_7_data_quality_report.md) · [Tổng kết](05_tong_ket_cleaning.md) |
| Kết quả và mẫu số | [Validation](05_4_final_validation_results.csv) · [EDA](06_eda_report.md) · [Ad Hoc](07_ad_hoc_report.md) |
| Mô hình và KPI | [Star Schema](08_star_schema_design.md) · [KPI](09_2_kpi_dictionary.md) · [DAX](09_3_dax_catalog.md) |
| Giao diện và kiểm thử | [Thiết kế](09_dashboard_plan.md) · [Thư mục kiểm thử](../PowerBI/11_Validation/) |

Các link trên tính từ Documentation. Khi viết README ở gốc, đổi đường dẫn tương ứng và chỉ liên kết tài liệu được phép chia sẻ.

## 5. Trình tự triển khai và nghiệm thu

1. **Chốt số liệu.** Đối chiếu từng kết luận với SQL, kỳ, bộ lọc, mẫu số và trang Power BI. Giải quyết S01–S03 còn mở hoặc ghi giới hạn. Chốt chung với báo cáo PDF.
2. **Viết bản chữ.** Viết tóm tắt, bốn nhóm phân tích và năm hành động trước. Đọc lại để loại phần lặp giữa Ad Hoc và dashboard.
3. **Chuẩn bị hình.** Chụp bốn trang và mô hình từ bản chốt. Có thể thêm hai ảnh chế độ phụ vào phần thu gọn nếu cần. Kiểm tra chữ, bộ lọc, chú thích và thông tin cá nhân. Giữ nguyên PBIX.
4. **Hoàn thiện kỹ thuật.** Kiểm tra thứ tự SQL trên môi trường riêng dùng dữ liệu được phép. Ghi điều kiện kết nối PostgreSQL, refresh và mốc kiểm tra. Nếu chưa chạy thử từ đầu, nêu rõ mức kiểm chứng.
5. **Dựng README ở gốc.** Thêm mục lục, ảnh có văn bản thay thế, liên kết tương đối đúng chữ hoa thường. Kiểm tra trên GitHub ở màn hình rộng và hẹp.
6. **Duyệt công khai.** Kiểm tra cả tài liệu được liên kết và lịch sử Git. Loại dữ liệu định danh, số thẻ, CVV, địa chỉ, thông tin kết nối và kết quả cấp cá nhân. Giữ PBIX và dữ liệu gốc nội bộ đến khi được phép chia sẻ.

Hoàn tất khi người đọc có thể nêu được kết quả chính sau phần mở đầu, lần từ một nhận định về số liệu nguồn, hiểu giới hạn dữ liệu và tìm được hướng dẫn tái lập. Kiểm tra cuối cùng phải xác nhận ảnh, PDF và README dùng cùng định nghĩa KPI.
