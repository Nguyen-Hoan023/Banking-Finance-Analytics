# 07 · Thực hành 9 câu Ad Hoc trên pgAdmin 4

[Mở file SQL A01–A09](../SQL/05_ad_hoc/01_a01_a09.sql)

## Cách thực hiện

1. Trong pgAdmin, chọn Databases → aurora_bank → Query Tool. Mở file SQL bằng Open File.
2. Bôi đen một khối từ dòng tiêu đề Axx đến dấu chấm phẩy cuối câu, gồm cả phần WITH nếu có. Nhấn F5 để chạy phần đã chọn. Không chạy riêng từng đoạn trong WITH. Chín câu độc lập, chỉ đọc và không cần COMMIT.
3. Trong Data Output, đối chiếu số dòng. Chọn Save results to file hoặc Download as CSV trên thanh công cụ kết quả. Lưu đủ các dòng với tên trong bảng. Nếu có tùy chọn, chọn UTF-8, dấu phẩy và tiêu đề cột. Giữ nguyên dấu ngoặc kép bao quanh trường có dấu phẩy.
4. Mở file bằng trình soạn thảo văn bản để kiểm tra dòng đầu là tên cột. Tránh lưu lại qua Excel vì có thể đổi mã MCC, ngày giờ hoặc ID. Gửi 9 CSV hoặc một ZIP, chỉ gửi kết quả truy vấn. Giữ file trong phạm vi dự án vì A02 có thông tin thu nhập kèm mã khách hàng.

| Câu | Tên CSV | Đơn vị mỗi dòng | Số dòng tham khảo, chưa tính tiêu đề |
|---|---|---|---:|
| A01 · Q5 | A01_errors.csv | Mã lỗi | 7 |
| A02 · Q6 | A02_top10.csv | Khách hàng tháng 10/2024 | 10 |
| A03 · Q7 | A03_mcc.csv | Ngành hàng | 10 |
| A04 · Q9 | A04_no_logs.csv | Thẻ | 5.250 |
| A05 · Q8 | A05_credit30.csv | Khách có thẻ Credit | 1.313 |
| A06 · Q10 | A06_states.csv | Khách và ngày | 32 |
| A07 · Q11 | A07_monthly.csv | Khách và tháng | 7.272 |
| A08 · Q12 | A08_gaps.csv | Khách có ít nhất hai lượt | 303 |
| A09 · Q13 | A09_outliers.csv | Giao dịch vượt P95 | 7.314 |

Các mốc trên đến từ lần chạy PostgreSQL 18 trên bản tạm dựng từ các cột cần thiết của CSV. Chưa xác minh trên database chính. Nếu có chênh lệch, giữ kết quả thực tế và ghi lại thay đổi về tháng, phạm vi hoặc điều kiện lọc. Không sửa số liệu cho khớp.

## Cách đọc SQL

- Đọc từ FROM và JOIN để biết dữ liệu từ đâu. WHERE lọc từng dòng trước khi tính. GROUP BY gộp theo đối tượng. HAVING lọc cả nhóm sau khi tính. ORDER BY sắp kết quả.
- WITH đặt tên cho kết quả trung gian trong một câu. Ví dụ ở A02, top10 là kết quả đã cộng chi từng khách. SELECT sau đó lấy thêm hồ sơ. Không có bảng nào được tạo.
- COUNT(*) đếm dòng. SUM(amount) cộng tiền. FILTER giới hạn riêng một phép tính và giữ các dòng khác để tính chỉ số còn lại.
- Chi trong A02, A03, A05, A07, A09 là amount > 0 AND NOT is_error như EDA. Gồm MCC 4829 và các lượt sau tháng hết hạn ghi nhận. Đây là chi dương quan sát được, chưa trừ hoàn tiền. A01, A04, A06, A08 xét cả lượt lỗi vì cần biết có phát sinh lượt thử hay không.
- Mốc chốt cố định là 31/10/2024. Điều kiện >= ngày đầu và < ngày sau kỳ giữ đủ giờ phút của ngày cuối, đồng thời tránh biến đổi cột thời gian trong WHERE.

## A01 · Tỷ lệ lỗi và số lần xuất hiện từng mã

**Câu hỏi.** Trong tổng số lượt thử, bao nhiêu lượt ghi lỗi và từng loại xuất hiện bao nhiêu lần?

1. totals đếm toàn bộ lượt thử. FILTER chỉ tính lượt có is_error vào failed. Đặt WHERE is_error ngay ở đây sẽ làm mất mẫu số.
2. codes chỉ đọc lượt lỗi. STRING_TO_TABLE tách chuỗi theo dấu phẩy, CROSS JOIN tạo một dòng cho từng mã của chính giao dịch đó. TRIM bỏ khoảng trắng để cùng một mã được đếm chung.
3. totals chỉ có một dòng nên CROSS JOIN cuối gắn ba chỉ số chung vào từng loại lỗi. 100.0 giữ phần thập phân, NULLIF tránh chia cho 0 và ROUND làm tròn đến hai chữ số.

**Đọc kết quả.** Đọc attempts, failed và error_pct ở dòng đầu. Tổng occurrences dự kiến 2.756, do 18 lượt có hai mã trong 2.738 lượt lỗi. Không cộng cột failed qua bảy dòng.

## A02 · Top 10 khách trong một tháng

**Câu hỏi.** Ai chi nhiều nhất trong tháng 10/2024 và hồ sơ thu nhập, giới tính ra sao?

1. Lọc thời gian và chi dương trước. GROUP BY client_id cộng mọi thẻ của cùng khách. spend_count là số lượt chi, spending là tổng tiền.
2. ORDER BY spending DESC, client_id xếp tiền cao trước và dùng ID nhỏ hơn khi bằng nhau. LIMIT 10 lấy đúng 10 khách nếu đủ mẫu.
3. JOIN sau khi lấy 10 khách giúp giảm số dòng cần ghép hồ sơ. ROW_NUMBER đánh số thứ tự từ 1 đến 10.

**Đọc kết quả.** Mỗi khách xuất hiện một lần. Muốn đổi sang tháng 9, thay hai mốc bằng 2024-09-01 và 2024-10-01. Đổi tên CSV để ghi rõ tháng. Thu nhập là dữ liệu hồ sơ, không phải thu nhập riêng của tháng đó.

## A03 · Top 10 MCC theo chi tiêu

**Câu hỏi.** Ngành hàng nào có tổng chi dương cao nhất trong 34 tháng?

1. Cộng tiền theo mcc rồi mới JOIN với mcc_codes theo mã. Có 109 mã nhưng chỉ 108 mô tả khác nhau. Nhóm theo description có thể gộp nhầm hai ngành.
2. ORDER BY spending DESC xếp theo tiền. Đổi sang spend_count sẽ trả lời câu hỏi khác về số lượt. ROW_NUMBER và LIMIT hoạt động như A02.

**Đọc kết quả.** Đối chiếu tổng spending của 10 dòng với E06, dự kiến 4.336.693,27. Giữ riêng mã chuyển tiền khi diễn giải.

## A04 · Thẻ mở trên hai năm và không có log

**Câu hỏi.** Những thẻ nào đủ tuổi theo tháng mở và không tìm thấy lượt thử nào trong kỳ?

1. Ngày mở đại diện cho tháng. Chọn trước tháng 10/2022 để chắc chắn vượt 24 tháng tại tháng 10/2024. Thẻ mở muộn nhất trong bộ này là 02/2020 nên điều kiện tuổi không loại thêm thẻ.
2. Với từng thẻ, NOT EXISTS kiểm tra có dòng khớp card_id hay không. SELECT 1 chỉ cần xác nhận sự tồn tại, không cần lấy chi tiết hay đếm tất cả lượt.
3. Không lọc lỗi trong truy vấn con. Thẻ có một lần thử PIN thất bại vẫn có log.

**Đọc kết quả.** Một khách có thể xuất hiện nhiều dòng. Đối chiếu 6.146 thẻ trừ 896 thẻ có log. Không suy ra thẻ chưa từng dùng trước 2022 hoặc có thể đóng.

## A05 · Chi Credit trong 30 ngày chia hạn mức ghi nhận

**Câu hỏi.** Mỗi khách có thẻ Credit đã chi bao nhiêu so với tổng hạn mức Credit ghi nhận?

1. per_card cộng chi từ 02/10 đến hết 31/10/2024 thành một dòng mỗi thẻ. Nếu ghép từng giao dịch với thẻ rồi cộng hạn mức, một thẻ có 10 lượt sẽ bị cộng hạn mức 10 lần.
2. Lấy cards_data làm bảng gốc, lọc Credit và LEFT JOIN để giữ cả thẻ không chi. COALESCE thay tổng chi vắng bằng 0. GROUP BY client_id cộng các thẻ từng khách.
3. Chia tổng chi cho tổng hạn mức rồi nhân 100. NULLIF giữ tỷ lệ trống khi hạn mức bằng 0. NULLS LAST đẩy trường hợp này xuống cuối.

**Đọc kết quả.** Ví dụ chi 300 trên hạn mức 2.000 tương ứng 15%. past_expiry_cards đếm thẻ qua tháng hết hạn trước tháng 10. Vẫn giữ chúng vì chưa có lịch sử gia hạn. Đây là tỷ lệ chi trên hạn mức danh mục, không đo dư nợ hay quá hạn. Không tự giới hạn kết quả ở 100%.

## A06 · Ít nhất ba bang trong một ngày

**Câu hỏi.** Những cặp khách–ngày nào có lượt tại ít nhất ba bang Mỹ khác nhau?

1. Trong bản đã kiểm tra, merchant_state có cả tên quốc gia. Biểu thức ~ '^[A-Z]{2}$' chọn đúng hai chữ in hoa và loại thêm DC vì đây là đặc khu. Khi thay nguồn cần kiểm lại danh sách mã.
2. ::date lấy ngày từ thời điểm ghi nhận. GROUP BY client_id và ngày gộp tất cả thẻ của khách trong ngày đó.
3. COUNT(DISTINCT merchant_state) chỉ đếm mỗi bang một lần. HAVING giữ nhóm từ ba bang. COUNT(*) và SUM(amount) dùng chính các lượt có bang hợp lệ, gồm lỗi, online và tiền âm.

**Đọc kết quả.** 32 dòng là số cặp khách–ngày, có thể trùng khách. signed_amount là tổng có dấu của các lượt trong phạm vi. Bang merchant chưa xác nhận nơi khách đứng hoặc hành vi gian lận.

## A07 · Chi tháng và lũy kế 24 tháng

**Câu hỏi.** Từng khách chi bao nhiêu mỗi tháng và cộng dồn được bao nhiêu đến cuối tháng đó?

1. customers chọn 303 khách có log. months dùng GENERATE_SERIES tạo 34 tháng. CROSS JOIN tạo lịch đủ cho từng khách, chỉ 303 × 34 dòng.
2. monthly dùng DATE_TRUNC đưa mọi ngày về đầu tháng, rồi gom chi một lần theo khách và tháng. COUNT(*) đếm cả lượt lỗi.
3. LEFT JOIN gắn số liệu vào lịch. attempts = 0 là tháng không có log. attempts > 0 và monthly_spending = 0 nghĩa là có log nhưng không có chi dương đủ điều kiện.
4. SUM(...) OVER cộng dồn mà vẫn giữ từng tháng. PARTITION BY bắt đầu lại cho mỗi khách. ORDER BY xác định thứ tự cộng. Vì đã gộp mỗi khách một dòng mỗi tháng nên không có tháng trùng trong một nhóm.
5. Lọc từ 11/2022 ở ngoài cùng để lũy kế giữ cả 10 tháng trước đó. Lọc sớm sẽ làm số lũy kế đầu kỳ mất phần lịch sử này.

**Đọc kết quả.** Mỗi khách có 24 dòng. Lũy kế tháng này bằng lũy kế tháng trước cộng chi tháng này. Chỉ cộng cột cumulative_spending của riêng tháng 10/2024 khi đối chiếu tổng 7.533.887,55. Không cộng lũy kế qua nhiều tháng.

## A08 · Khoảng nghỉ dài nhất giữa hai lượt

**Câu hỏi.** Khách nào từng có hai lượt liên tiếp cách nhau hơn 30 ngày?

1. LAG lấy thời điểm của dòng trước trong cùng khách. Sắp theo thời gian rồi ID để xử lý trường hợp trùng thời điểm. Dùng cả lượt lỗi theo Q12.
2. Loại dòng đầu mỗi khách vì chưa có lần trước. Sắp khoảng cách giảm dần trong từng khách. DISTINCT ON của PostgreSQL giữ dòng đầu mỗi khách, tức khoảng dài nhất. Nếu bằng nhau, chọn khoảng kết thúc sớm hơn.
3. EXTRACT(EPOCH ...) đổi khoảng nghỉ ra giây, chia 86.400 ra ngày. Cờ dùng thời lượng gốc trước khi làm tròn. Đúng 30 ngày chưa vượt ngưỡng.

**Đọc kết quả.** Xuất đủ 303 dòng để có mẫu số. Lọc over_30_days = true khi cần danh sách cảnh báo, dự kiến 14 khách. Nếu muốn chỉ xuất cảnh báo, thêm AND next_at - previous_at > INTERVAL '30 days' sau WHERE previous_at IS NOT NULL. Khoảng từ lần cuối đến ngày chốt nằm ngoài Q12.

## A09 · Giao dịch vượt P95 của MCC

**Câu hỏi.** Giao dịch nào vượt phân vị 95 của chính ngành hàng đó?

1. spend chỉ giữ ID, MCC, amount của lượt chi hợp lệ. Dùng cùng tập cho cả tính ngưỡng và so sánh.
2. PERCENTILE_CONT sắp số tiền trong từng MCC và nội suy khi phân vị nằm giữa hai giá trị. 0.50 cho trung vị và 0.95 cho ngưỡng cao. sample_size giúp nhận ra ngành có ít lượt.
3. Ghép ngưỡng về từng giao dịch theo MCC. WHERE dùng dấu > nên số tiền bằng P95 bị loại. So sánh trước khi làm tròn. Cột is_outlier luôn đúng trong file đã lọc.

**Đọc kết quả.** Tỷ lệ vượt ngưỡng có thể khác 5% do nhiều giao dịch cùng giá trị. Một lượt vượt P95 là tín hiệu để xem xét. Chưa có nhãn xác nhận gian lận.

## Sau khi xuất CSV

Gửi nguyên bộ theo tên trên. Nếu gửi theo đợt, nhóm A01–A03, A04–A06 và A07–A09. Khi nhận file sẽ đối chiếu số dòng, đơn vị tính, mẫu số và tổng kiểm soát trước khi ghi nhận xét cho từng yêu cầu. Phần dashboard và kiến nghị chiến lược được giữ riêng.
