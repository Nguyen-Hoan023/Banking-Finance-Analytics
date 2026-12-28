# 09.2 · Aurora Bank | Từ điển KPI và nghiệm thu V2

**Phạm vi đã duyệt** · 4 trang, mỗi trang 5 thẻ KPI. Spending Customers sử dụng ở hai trang nên chỉ cần 19 measure thẻ riêng. Số trong tài liệu là mốc kiểm tra cho bản dữ liệu hiện tại, không đưa hằng số kết quả vào measure.

[Bản xem trước](../PowerBI/Preview/V2/Aurora_V2.html) · [Tra từng công thức và định dạng theo số thứ tự](09_3_dax_catalog.md) · [Chạy thử trước khi lưu](../PowerBI/09_KPI/01_preview.dax) · [Kiểm tra sau khi lưu](../PowerBI/09_KPI/02_after_save.dax) · [Cột phân nhóm và ma trận](../PowerBI/09_KPI/03_segments.dax) · [Mã lỗi và Credit ít dùng](../PowerBI/09_KPI/04_details.dax) · [Kiểm tra CSV độc lập](../PowerBI/09_KPI/verify_csv.py)

## 1. Điều kiện tính chung

| Ký hiệu | Phạm vi |
|---|---|
| H | Hồ sơ DimCustomer, chịu bộ lọc khách, không đổi theo ngày hay kênh. Chưa có chuỗi lịch sử tài chính. |
| T | Danh mục DimCard. Truyền tập khách qua TREATAS. Tính mỗi thẻ một lần kể cả thẻ không có log. Không tái dựng thẻ còn hiệu lực tại từng tháng. |
| L | Một dòng FactTransaction là một lượt thử gồm lỗi, hoàn, số 0 và sau hạn. Lọc theo ngày giao dịch, khách, thẻ, ngành và các thuộc tính giao dịch có liên quan. |
| C | Tập L có is_error = FALSE và amount > 0. Gồm MCC 4829 ở mốc gốc. Khi loại chuyển tiền, áp dụng nhất quán cho cả tử số và mẫu số hành vi. |
| W | Cửa sổ riêng kết thúc ở ngày cuối được chọn, tối đa ngày cuối log. Không dùng TODAY. |

Bốn quan hệ Active, Single từ mỗi Dim sang Fact. Cột nối ngày là transaction_date, không phải transaction_datetime. Giữ đủ lịch, lọc báo cáo 01/01/2022–31/10/2024. Không lọc mặc định is_error, amount, transaction_type, is_after_expiry hoặc errors trên toàn báo cáo. Khi cần lọc loại giao dịch, dùng đúng measure thay vì làm mất mẫu số.

Số thiếu căn cứ để tính hiển thị “—” kèm lý do. Có lượt nhưng không có lỗi thì số lỗi là 0. Không có lượt thì tỷ lệ lỗi trống. Số thẻ thiếu log là hiệu hai tập cùng phạm vi, không đồng nghĩa thẻ đã ngừng hoạt động. Không cộng distinct count qua các tháng. Tỷ lệ là số thập phân, định dạng % đúng một lần. Số tiền dùng USD. Không dùng FORMAT trên measure số trừ nhãn văn bản.

## 2. Từ điển 20 vị trí KPI

Số trong cột DAX trỏ tới mục cùng số trong danh mục công thức. Giá trị mặc định là toàn kỳ 34 tháng trừ trường hợp W.

### 01 · Tổng quan

| DAX | Thẻ | Công thức và bộ lọc | Mốc đối chiếu |
|---:|---|---|---:|
| 9 | Gross Spending | Tổng amount trong C | 7.533.887,55 USD |
| 10 | Net Spending | Tổng có dấu trên L không lỗi, gồm cả hoàn tiền | 6.706.704,55 USD |
| 13 | Spending Customers | Đếm client_id khác nhau trong C | 303 |
| 12 | Purchase Transactions | Đếm dòng trong C. Do gồm chuyển tiền, nhãn tiếng Việt là “Lượt chi” | 146.292 |
| 15 | ATV | Gross Spending / Purchase Transactions | 51,50 USD |

- Xu hướng dùng 9, 10 hoặc 6 (Attempts, tổng lượt). Trục năm-tháng. Tooltip 26 tính chi/ngày theo số ngày lịch được chọn trong phạm vi nguồn.
- Động lực tăng trưởng dùng 13 × 16 × 15 = 9. Frequency = 146.292 / 303 = 482,812 lượt/khách **trong 34 tháng**. Hoàn tiền 11 là trị tuyệt đối của các khoản âm không lỗi, bằng 827.183 USD. Chi ròng = 9 − 11.
- 60–87 là các phép so kỳ. PY lấy đúng tháng của năm trước, Delta = hiện tại − PY, YoY = Delta / PY nếu PY dương. Chỉ so tháng đầy đủ, liền mạch, có kỳ gốc trong phạm vi. Lọc 01–10/2024 cho bảng so 10 tháng, giữ tất cả thẻ cùng kỳ. Khi xem 34 tháng, YoY toàn kỳ trống. Tại từng tháng trên biểu đồ có thể có PY. Nếu muốn giữ thẻ toàn kỳ và biểu đồ riêng 10 tháng như prototype, dùng bộ lọc riêng từng visual và ghi rõ kỳ.
- Ngành hàng dùng 9, 12, 15, 25, 62. Trục mcc_label, mẫu số 25 bỏ lọc mã và nhãn, giữ điều kiện chuyển tiền. Top 10 chi 4.336.693,27 USD. Bỏ MCC 4829 còn 6.958.147,55 USD trên toàn mẫu.
- Địa bàn dùng 88 Direct State Spending cho 50 bang, chỉ Chip và Swipe. Drill bang → thành phố. Dùng cặp bang–thành phố để tránh trùng tên. Q1 năm 2023 dùng Attempts = 55.507. Khi so sánh khu vực, không dùng GPS khách thay vị trí merchant.

### 02 · Khách hàng & Marketing

| DAX | Thẻ | Công thức và bộ lọc | Mốc |
|---:|---|---|---:|
| 4 | Customers | Đếm H | 2.000 |
| 13 | Spending Customers | Cùng measure trang 01, đếm khách trong C | 303 |
| 17 | Spending per Customer | Tổng C / khách có chi, không chia cho cả 2.000 | 24.864,32 USD |
| 20 | Average Annual Income | Trung bình yearly_income cấp H | 45.715,88 USD |
| 43 / 39 | Potential VIP / High Income Profiles | Số ứng viên đủ điều kiện W trên số hồ sơ thu nhập cao của phân khúc. Hiển thị hai số riêng | 23 / 200 |

- Ngũ phân vị thu nhập chia trên toàn bộ hồ sơ. Mỗi nhóm 400 hồ sơ tại bản hiện tại. Biểu đồ dùng 17 kèm 4, 7 và 13. Tuổi dùng current_age, không tính lại. Khi sinh từ 1997, 236 hồ sơ và không có log. Không xếp hạng mức chi Gen Z.
- Ngưỡng VIP theo P90 toàn danh mục (68.765,20 USD), lấy thu nhập ≥ ngưỡng, giữ đồng hạng. Đây là tiêu chí thay thế do thiếu tài sản ròng. W lấy 12 tháng hoàn chỉnh gần nhất. Nếu chọn giữa tháng, lùi về cuối tháng trước. Chưa đủ 12 tháng thì trả trống. Hành vi VIP xét toàn bộ thẻ và ngành. Không cho bộ lọc kênh, lỗi hay thương hiệu tác động lên khu vực này.
- Mốc 11/2023–10/2024, 39 → 41 → 43 → 92 lần lượt là 200 hồ sơ → 23 có log → 23 chi ≥9 tháng → 23 chi đủ 12 tháng. Số 177 còn lại chưa đủ bằng chứng. Không nhầm với Top 10 khách chi tiêu cao tháng 10.
- Thị hiếu VIP dùng 46 và 47 theo mcc_label, cùng cửa sổ, toàn bộ MCC. Mốc 5541 của VIP là 7,82%. Không dùng slicer loại MCC trong biểu đồ này.
- Chi tiết Credit ít dùng ở file 04 là **quy ước thử nghiệm**. Chọn chủ Credit có ít nhất một lượt Credit mỗi tháng trong 12 tháng cuối để hạn chế thiếu lịch sử. Lượt chi Credit / 12, giữ cả tần suất 0 nếu có log nhưng chưa có chi. 156 người đủ quan sát, P25 toàn nhóm 4,3958 lượt/tháng, 39 người ở hoặc dưới mốc và 15 người đồng thời ≥740 điểm. Mẫu này loại người không giao dịch Credit hằng tháng, không suy rộng cho tất cả chủ thẻ. Không áp lọc loại thẻ, kênh, merchant hay mã lỗi cho visual này.

### 03 · Thẻ & trải nghiệm

| DAX | Thẻ | Công thức và bộ lọc | Mốc |
|---:|---|---|---:|
| 5 | Cards | Đếm T | 6.146 |
| 22 | Card Coverage | Mã thẻ khác nhau trong L / số thẻ T | 896 / 6.146 = 14,58% |
| 6 | Attempts | Đếm L | 157.224 |
| 28 | Error Rate | 27 / 6. Đếm mỗi lượt lỗi một lần | 2.738 / 157.224 = 1,74% |
| 30 | Bad PIN Attempts | L có is_bad_pin, gồm lượt đa lỗi | 395 |

- Giữ bộ lọc loại thẻ, thương hiệu, nhóm khách và ngày cho độ phủ. Không để lựa chọn mã lỗi, MCC, kênh thu hẹp tử số độ phủ. Thẻ thiếu log 23 = 5.250. Đếm và tính tỷ trọng thương hiệu trên toàn bộ thẻ bằng 5 và Show value as % of grand total trong phạm vi danh mục.
- Hiệu quả theo thẻ dùng 18, 19, chỉ chia cho thẻ trong C. Credit có 297 thẻ có chi, 44.706 lượt. Debit 524 thẻ, 92.930 lượt. Prepaid 75 thẻ, 8.656 lượt. Kênh giao dịch dùng 6.
- 29 = tỷ lệ không ghi lỗi 98,26%. 31 = 198 khách gặp PIN. 32 = 395 × 1.000 / 157.224 = 2,512 trên 1.000 lượt. Không dùng số định dạng %. Chip Debit = 264 / 71.962. Không có cờ lượt yêu cầu PIN. 89 dùng khi cần tỷ trọng Bad PIN trên các lượt lỗi.
- Dùng 7 measure mã lỗi ở file 04 làm giá trị trong Matrix, bật hiển thị giá trị theo hàng. Mỗi mã được đếm riêng kể cả lỗi ghép. 2.756 lần xuất hiện mã so với 2.738 lượt lỗi. Không tách dòng fact hay lấy tổng của 7 mã làm KPI. Không dùng cột errors làm slicer lọc mẫu số.

### 04 · Tín dụng & cảnh báo

| DAX | Thẻ | Công thức và bộ lọc | Mốc |
|---:|---|---|---:|
| 33 | Median Credit Score | Trung vị điểm của H | 711,5 |
| 34 | Median Debt Ratio | Trung vị tỷ số nợ/thu nhập năm của từng khách H | 142,10% |
| 36 / 37 | Review Customers / Review Share | Poor hoặc Fair và tỷ số > P75 toàn danh mục, chia số hồ sơ trong phạm vi | 136 / 2.000 = 6,8% |
| 55 | Multi State Alerts | Số cặp khách–ngày có ít nhất 3 bang Mỹ khác nhau, mọi lượt như A06 | 32 cặp, 31 khách |
| 57 | Outlier Transactions | Đếm từng lượt C vượt P95 của MCC tương ứng, ngưỡng từ toàn kỳ | 7.314 |

**Ma trận tài chính** · Rows = credit_score_bucket sắp theo score_sort. Columns = debt_ratio_group. Values = Risk Cell, nền theo Risk Color. Tắt tổng cột ở cuối bảng nếu không cần. Tỷ lệ trong mỗi ô = số khách ô / số khách hàng cùng nhóm điểm. Dùng Risk Row Share làm chỉ số số học. Màu cam chỉ dành cho 2 ô cần rà soát. Không lọc thẻ KPI theo ô nếu muốn giữ mẫu số toàn danh mục.

| Nhóm | Q1 | Q2 | Q3 | Q4 | Tổng |
|---|---:|---:|---:|---:|---:|
| Poor | 11 | 18 | 25 | 27 | 81 |
| Fair | 46 | 67 | 126 | 109 | 348 |
| Good | 257 | 250 | 210 | 214 | 931 |
| Very Good | 136 | 126 | 98 | 114 | 474 |
| Excellent | 50 | 39 | 41 | 36 | 166 |

Ngưỡng toàn mẫu xấp xỉ 69,36%, 142,10%, 195,90%. Phân nhóm bằng giá trị gốc chưa làm tròn. Q4 gồm 500 người, trong đó 27 + 109 = 136 hồ sơ cần rà soát. Đây không phải tỷ lệ nợ xấu. Scatter dùng yearly_income và total_debt theo một mã khách, tắt chi tiết định danh và xuất dữ liệu cá nhân.

**Bảng chuẩn 04B thay số liệu ghi trong lời mô tả V2 trước đây** · W = 02–31/10/2024, gồm cả hai đầu. Dùng 48, 52, 50, 53, 54 theo thứ tự dưới. Nhóm điểm lọc chủ thẻ qua TREATAS. Không lọc thương hiệu, kênh hay MCC cho bảng toàn bộ Credit.

| Điểm | Chủ Credit | Có chi | Tổng hạn mức 0 | Đủ tính trung vị | Trung vị |
|---|---:|---:|---:|---:|---:|
| Poor | 35 | 3 | 0 | 3 | 2,01% |
| Fair | 189 | 23 | 2 | 23 | 2,53% |
| Good | 635 | 92 | 7 | 90 | 1,76% |
| Very Good | 332 | 49 | 2 | 49 | 1,96% |
| Excellent | 122 | 14 | 1 | 14 | 1,60% |
| Tổng | 1.313 | 181 | 12 | 179 | 1,96% |

Tổng chi Credit 83.797,76 USD, hạn mức ghi nhận 22.985.700 USD. Mỗi thẻ tính một lần. 12 khách có tổng hạn mức 0, chỉ 2 người trong số đó có chi. Lấy trung vị từng tỷ lệ của 179 người, không chia hai tổng, không lấy trung bình các trung vị. 90 chỉ dùng ở mức khách để kiểm tra nội bộ. Giữ thẻ qua tháng hết hạn như A05. Thiếu lịch sử gia hạn và dư nợ sao kê, không suy ra quá hạn hoặc khả năng vỡ nợ.

**Tín hiệu** · 55 giữ kỳ và nhóm khách, bỏ filter thẻ, kênh, ngành và địa bàn. Không lọc trạng thái lỗi hoặc tiền. 56–59, 91 tính ngưỡng lịch sử cố định từng MCC từ chi dương không lỗi. Lọc kỳ chỉ thay tập lượt được so. Tổng tiền của toàn bộ lượt vượt ngưỡng 1.132.519,76 USD, chiếm 15,03%. Không cộng cảnh báo khách–ngày với số lượt. Không dùng ngưỡng tính từ tương lai cho cảnh báo thời gian thực.

## 3. Trình tự thực hiện trên Power BI Desktop qua MCP

1. **Trước kết nối** · Chốt từ điển này và rà soát các mốc CSV. Chưa ghi gì vào PBIX. Khi làm việc qua MCP, mở đúng Aurora_Bank_Analytics.pbix. Tạo bản sao trước khi thay đổi.
2. **Đọc model** · Chọn đúng phiên Desktop. Kiểm kê 5 bảng, tên và kiểu cột, 4 quan hệ, bảng ngày, 9 measure của bước 08 và các trùng tên. So với [thiết kế](08_star_schema_design.md). Xác minh cột tỷ số lưu dưới dạng 1,42099 cho 142,099% và khóa MCC dạng text. Nếu tên khác, điều chỉnh tham chiếu theo model thật.
3. **Thử trước khi ghi** · Chạy toàn bộ 01_preview.dax bằng DAX Query View → Run hoặc công cụ truy vấn MCP. DEFINE chỉ có hiệu lực trong truy vấn. Không chọn Update model khi đang thử. Kỳ vọng 79 PASS. Nếu lỗi cú pháp hoặc CHECK, xem test đầu tiên, sửa nguyên nhân rồi chạy lại. Nếu chạy thủ công dùng dấu phẩy theo cú pháp chuẩn của file.
4. **Triển khai** · Chia theo nhóm phụ thuộc trong danh mục. Tái sử dụng measure trùng và tương đương. Rà công thức nếu trùng tên nhưng khác logic. Không tạo bản sao 08. Dùng display folder theo trang, ẩn helper sau kiểm tra. Không cần đặt 92 measure lên canvas. Nếu chỉ lưu một phần, truy vấn 02 cần các measure được tham chiếu và toàn bộ phụ thuộc của chúng.
5. **Tạo phân khúc** · Dùng file 03, lần lượt 4 New column trong DimCustomer rồi 3 New measure. Chọn credit_score_bucket → Sort by column → score_sort. Đối chiếu 20 ô ma trận và số người từng ngũ phân vị. Kiểm tra màu, mẫu số khi lọc và sau Reset.
6. **Đối chiếu sau lưu** · Chạy file 02_after_save.dax không có DEFINE để kiểm tra công thức thật. Sau đó chạy thử file 04_details.dax (10 kiểm tra) rồi mới lưu các measure mở rộng phù hợp. Không cộng 79 và 79 thành số bài thử khác nhau.
7. **Nghiệm thu trước khi dựng** · Xem cùng kỳ, 2022 thiếu PY, tháng 12/2024 ngoài nguồn, nhóm Gen Z không có log, nhóm Good, thẻ Credit hạn mức 0, chip Debit và ma trận. Rà chi phí tính P95 và VIP trên model thực. Nếu cần tối ưu, chỉ tính sẵn ngưỡng lịch sử cố định ở nguồn sau khi kiểm tra lại tổng. Lưu PBIX khi kết quả đúng. Chỉ sau đó mới dựng từng trang.

**Kiểm tra riêng trang 04** · Chạy [05_matrix_checks.dax](../PowerBI/09_KPI/05_matrix_checks.dax) sau bước 5 để kiểm 20 số khách, 20 tỷ trọng hàng và 25 giá trị Credit theo nhóm điểm. Kỳ vọng 65 PASS. Đây là đối chiếu bổ sung, có vài chỉ tiêu trùng file 02.

## 4. Kiểm tra dữ liệu khi làm mới

Trong thư mục gốc chạy `python PowerBI/09_KPI/verify_csv.py` với pandas để tính lại các mốc. Chạy lại [38 kiểm tra SQL](../SQL/06_data_modeling/02_validate_views.sql) trên bản nguồn hiện tại và kiểm tra ngày, ID, chủ thẻ, dòng thiếu, tiền âm, mã lỗi. Script Python kiểm tra 4 CSV gốc của dự án này, không kết nối PostgreSQL. Khi có kỳ mới, đối soát lại các hằng số kiểm thử và phạm vi nguồn trước khi thay đổi mốc. Không sửa dữ liệu để khớp số cũ.
