-- Aurora Bank | Phase 04.1 | PostgreSQL | Chỉ SELECT, mỗi câu độc lập.
-- Trong pgAdmin, chọn từ SELECT/WITH tới dấu chấm phẩy của một câu rồi nhấn F5.
-- U01–U14: users_data. U15–U16: đối chiếu chéo, không thay đổi bảng nào.
-- Hướng dẫn chi tiết: Documentation/04_1_users_data_profiling.md

-- U01 · Kiểm tra đúng database và số khách hàng
-- Mỗi dòng được kỳ vọng là một hồ sơ. Nếu ID thiếu hoặc lặp, số khách và mẫu số phân khúc có thể sai ngay từ đầu.
SELECT current_database() AS db,
       COUNT(*) AS total_rows,
       COUNT(id) AS non_null_ids,
       COUNT(DISTINCT id) AS distinct_ids,
       COUNT(*) - COUNT(id) AS missing_ids,
       COUNT(id) - COUNT(DISTINCT id) AS duplicate_excess,
       MIN(id) AS min_id, MAX(id) AS max_id
FROM public.users_data;
-- Đối chiếu: `aurora_bank` · 2.000 dòng · 2.000 ID khác nhau · 0 thiếu · 0 dư · ID từ 0 tới 1.999.
-- Xử lý đề xuất: Giữ ID 0. Đây là mã hợp lệ. Khóa chính đã chặn NULL và trùng ID khi nạp. Nếu kết quả lệch, kiểm tra tên database và lịch sử import rồi mới phân tích tiếp.

-- U02 · Tìm NULL, chuỗi trắng và khoảng trắng ở cả 14 cột
-- Ô NULL, ô chứa khoảng trắng và mã như N/A có thể làm sai số hồ sơ đủ điều kiện. Số 0 có thể hoàn toàn hợp lệ.
SELECT f.key AS column_name,
       COUNT(*) FILTER (WHERE f.value IS NULL) AS nulls,
       COUNT(*) FILTER (WHERE f.value ~ '^[[:space:]]*$') AS blanks,
       COUNT(*) FILTER (
           WHERE f.value ~ '^[[:space:]]|[[:space:]]$'
             AND f.value !~ '^[[:space:]]*$'
       ) AS padded,
       COUNT(*) FILTER (
           WHERE lower(btrim(f.value)) IN ('na','n/a','null','unknown','-')
       ) AS possible_missing_codes
FROM public.users_data AS u
CROSS JOIN LATERAL jsonb_each_text(to_jsonb(u)) AS f
GROUP BY f.key
ORDER BY f.key;
-- Đối chiếu: 14 dòng kết quả. Cả bốn bộ đếm đều bằng 0 ở mỗi dòng.
-- Xử lý đề xuất: Không cần điền thiếu. Kiểm tra U07 và U12 vẫn cần thiết vì một chuỗi có nội dung vẫn có thể sai định dạng. Nếu xuất hiện mã giả thiếu, xác nhận ý nghĩa trước khi chuyển thành NULL.

-- U03 · Phân biệt trùng hồ sơ và dùng chung địa chỉ
-- Hai ID khác nhau có thể mang cùng nội dung. Một địa chỉ cũng có thể thuộc nhiều người. Xóa nhầm sẽ làm mất khách và giao dịch liên quan.
WITH same_profile AS (
    SELECT COUNT(*) AS n
    FROM public.users_data AS u
    GROUP BY (to_jsonb(u) - 'id')
    HAVING COUNT(*) > 1
), shared_address AS (
    SELECT COUNT(*) AS n
    FROM public.users_data
    WHERE NULLIF(btrim(address), '') IS NOT NULL
    GROUP BY lower(btrim(address))
    HAVING COUNT(*) > 1
)
SELECT 'same_13_fields' AS test, COUNT(*) AS groups_found,
       COALESCE(SUM(n), 0) AS rows_in_groups
FROM same_profile
UNION ALL
SELECT 'shared_address', COUNT(*), COALESCE(SUM(n), 0)
FROM shared_address;
-- Đối chiếu: Không có cặp hồ sơ trùng cả 13 thuộc tính. Có 1 nhóm địa chỉ sau chuẩn hóa với 2 hồ sơ.
-- Xử lý đề xuất: Giữ cả hai. Chưa chứng minh đây là cùng một người. Phép thử này cũng không phát hiện mọi trường hợp một người có nhiều ID.

-- U04 · Kiểm tra nhãn giới tính trước khi phân khúc
-- Nhãn viết hoa hoặc có khoảng trắng khác nhau có thể bị tách thành nhiều nhóm trên Power BI.
SELECT lower(btrim(gender)) AS normalized_gender,
       COUNT(DISTINCT gender) AS raw_variants,
       COUNT(*) AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM public.users_data
GROUP BY lower(btrim(gender))
ORDER BY customers DESC;
-- Đối chiếu: Female 1.016 người (50,80%) và Male 984 người (49,20%). Mỗi nhóm có một dạng viết.
-- Xử lý đề xuất: Không cần gộp thêm. Tỷ trọng mô tả tập hồ sơ. Không dùng nó làm tỷ trọng của khách có giao dịch.

-- U05 · Kiểm tra miền tuổi, năm sinh và tuổi nghỉ hưu
-- Tuổi phản ánh thông tin ghi trong hồ sơ. Cần phân biệt giá trị không hợp lệ với giá trị hiếm và tuổi nghỉ hưu do khách khai báo.
SELECT MIN(current_age) AS age_min, MAX(current_age) AS age_max,
       MIN(birth_year) AS year_min, MAX(birth_year) AS year_max,
       MIN(retirement_age) AS retirement_min, MAX(retirement_age) AS retirement_max,
       COUNT(*) FILTER (WHERE birth_month NOT BETWEEN 1 AND 12) AS bad_month,
       COUNT(*) FILTER (WHERE birth_year > 2024 OR current_age < 0
                         OR retirement_age < 0) AS impossible_values,
       COUNT(*) FILTER (WHERE current_age >= 100) AS age_100_plus,
       COUNT(*) FILTER (WHERE current_age >= retirement_age) AS at_or_above_retirement
FROM public.users_data;
-- Đối chiếu: Tuổi 18–101, năm sinh 1918–2002, tuổi nghỉ hưu 50–79. Không có tháng sai hoặc giá trị vi phạm các điều kiện trên. 1 khách từ 100 tuổi và 302 người đạt hoặc vượt tuổi nghỉ hưu khai báo.
-- Xử lý đề xuất: Giữ khách 101 tuổi để xác minh. Chưa có cờ tình trạng việc làm nên 302 trường hợp không tương đương 302 người đã nghỉ hưu.

-- U06 · Phân bố tuổi ghi nhận trong hồ sơ. Không quy đổi hoặc tạo cột tuổi.
SELECT current_age, COUNT(*) AS customers
FROM public.users_data
GROUP BY current_age
ORDER BY current_age;
-- 80 giá trị tuổi, từ 18 đến 101. Chưa biết thời điểm ghi nhận.

-- U07 · Kiểm tra định dạng ba cột tiền trước khi ép kiểu
-- Ba cột tiền trong bảng đang là TEXT. So sánh hoặc sắp xếp dạng chuỗi sẽ không cho thứ tự tiền tệ đáng tin cậy. Ép kiểu trực tiếp khi còn dấu $ sẽ báo lỗi.
WITH money AS (
    SELECT m.field, m.raw_value
    FROM public.users_data AS u
    CROSS JOIN LATERAL (VALUES
        ('per_capita_income', u.per_capita_income),
        ('yearly_income',     u.yearly_income),
        ('total_debt',        u.total_debt)
    ) AS m(field, raw_value)
)
SELECT field, COUNT(*) AS total,
       COUNT(*) FILTER (WHERE raw_value LIKE '$%') AS dollar_prefix,
       COUNT(*) FILTER (
           WHERE raw_value IS NULL
              OR btrim(raw_value) !~ '^[$][+-]?[0-9]+([.][0-9]{1,2})?$'
       ) AS needs_review
FROM money
GROUP BY field ORDER BY field;
-- Đối chiếu: Mỗi trường có 2.000 chuỗi bắt đầu bằng `$`, không trường nào cần kiểm tra thêm theo mẫu trên.
-- Xử lý đề xuất: Có thể đề xuất chuyển sang NUMERIC ở Phase 05 sau khi xác nhận đơn vị. Nếu `needs_review > 0`, xem lại quy tắc trước khi diễn giải U08–U10. Không xóa mọi ký tự ngoài chữ số vì có thể mất dấu âm và phần lẻ.

-- U08 · Đọc phân phối thu nhập và nợ sau khi chuyển kiểu thử
-- Kiểm tra số âm, số 0 và khoảng giá trị trước khi tính trung bình hoặc tỷ số. Số nợ bằng 0 và ô nợ trống có ý nghĩa khác nhau.
WITH money AS (
    SELECT m.field,
           CASE WHEN btrim(m.raw_value) ~ '^[$][+-]?[0-9]+([.][0-9]{1,2})?$'
                THEN substr(btrim(m.raw_value), 2)::numeric END AS val
    FROM public.users_data AS u
    CROSS JOIN LATERAL (VALUES
        ('per_capita_income', u.per_capita_income),
        ('yearly_income',     u.yearly_income),
        ('total_debt',        u.total_debt)
    ) AS m(field, raw_value)
)
SELECT field, COUNT(val) AS valid_n,
       COUNT(*) FILTER (WHERE val = 0) AS zero_n,
       COUNT(*) FILTER (WHERE val < 0) AS negative_n,
       MIN(val) AS min_value,
       percentile_cont(0.5) WITHIN GROUP (ORDER BY val) AS median_value,
       ROUND(AVG(val), 2) AS mean_value, MAX(val) AS max_value
FROM money
GROUP BY field ORDER BY field;
-- Đối chiếu: Cả ba trường có 2.000 số hợp lệ, không có số âm. Thu nhập năm thấp nhất là 1, bình quân 45.715,88 và trung vị 40.744,50. Có 15 giá trị thu nhập bình quân đầu người bằng 0 và 102 hồ sơ nợ bằng 0.
-- Xử lý đề xuất: Giữ các số 0. Kiểm tra nhóm thu nhập cực thấp với U09–U10. Không dùng `per_capita_income` thay cho `yearly_income`. Không diễn giải tổng nợ chia thu nhập năm thành DTI tháng.

-- U09 · Dùng IQR để tìm các giá trị cần rà soát
-- Số tiền có thể hợp lệ về định dạng nhưng lớn hoặc nhỏ khác thường so với phần còn lại. Đây là bước chọn hồ sơ để xem xét trước khi phân khúc.
WITH money AS (
    SELECT m.field,
           CASE WHEN btrim(m.raw_value) ~ '^[$][+-]?[0-9]+([.][0-9]{1,2})?$'
                THEN substr(btrim(m.raw_value), 2)::numeric END AS val
    FROM public.users_data AS u
    CROSS JOIN LATERAL (VALUES
        ('per_capita_income', u.per_capita_income),
        ('yearly_income',     u.yearly_income),
        ('total_debt',        u.total_debt)
    ) AS m(field, raw_value)
), quartiles AS (
    SELECT field,
           percentile_cont(0.25) WITHIN GROUP (ORDER BY val) AS q1,
           percentile_cont(0.75) WITHIN GROUP (ORDER BY val) AS q3
    FROM money GROUP BY field
), bounds AS (
    SELECT field, q1, q3,
           q1 - 1.5 * (q3 - q1) AS low_cut,
           q3 + 1.5 * (q3 - q1) AS high_cut
    FROM quartiles
)
SELECT b.field, b.q1, b.q3, b.low_cut, b.high_cut,
       COUNT(*) FILTER (WHERE m.val < b.low_cut) AS low_n,
       COUNT(*) FILTER (WHERE m.val > b.high_cut) AS high_n
FROM bounds b JOIN money m USING (field)
GROUP BY b.field, b.q1, b.q3, b.low_cut, b.high_cut
ORDER BY b.field;
-- Đối chiếu: Thu nhập năm có Q1 = 32.818,5 và Q3 = 52.698,5. IQR = 19.880. Dưới 2.998,5 có 15 hồ sơ, trên 82.518,5 có 103 hồ sơ. Tổng nợ có 51 hồ sơ vượt ngưỡng trên 186.696,125.
-- Xử lý đề xuất: IQR chỉ dùng mô tả. Giữ nguyên mọi giá trị tài chính và toàn bộ hồ sơ. Các cờ giữa các cột có thể trùng khách. Không cộng chúng để suy ra số người bất thường.

-- U10 · Kiểm tra các dấu hiệu tài chính có cùng xuất hiện không
-- U08 và U09 đều cho ra con số 15. Hai nhóm bằng số lượng chưa chắc cùng người. Cần kiểm tra trên từng hồ sơ.
WITH x AS (
    SELECT CASE WHEN btrim(yearly_income) ~ '^[$][+-]?[0-9]+([.][0-9]{1,2})?$'
                THEN substr(btrim(yearly_income),2)::numeric END AS income,
           CASE WHEN btrim(per_capita_income) ~ '^[$][+-]?[0-9]+([.][0-9]{1,2})?$'
                THEN substr(btrim(per_capita_income),2)::numeric END AS per_capita,
           CASE WHEN btrim(total_debt) ~ '^[$][+-]?[0-9]+([.][0-9]{1,2})?$'
                THEN substr(btrim(total_debt),2)::numeric END AS debt
    FROM public.users_data
), q AS (
    SELECT percentile_cont(0.25) WITHIN GROUP (ORDER BY income) AS q1,
           percentile_cont(0.75) WITHIN GROUP (ORDER BY income) AS q3
    FROM x
)
SELECT (income < q1 - 1.5*(q3-q1)) AS low_income,
       (per_capita = 0) AS zero_per_capita,
       COUNT(*) AS customers,
       COUNT(*) FILTER (WHERE debt > 0) AS with_debt,
       COUNT(*) FILTER (WHERE debt = 0) AS no_debt
FROM x CROSS JOIN q
GROUP BY 1, 2 ORDER BY 1 DESC, 2 DESC;
-- Đối chiếu: Cả 15 người có thu nhập năm dưới ngưỡng IQR đều có thu nhập bình quân đầu người bằng 0. Trong số này 11 người có nợ dương và 4 người nợ bằng 0. 1.985 khách còn lại không có cả hai dấu hiệu.
-- Xử lý đề xuất: Kiểm tra định nghĩa hai cột, đơn vị và mã thay cho thiếu. Giữ nguyên số liệu khi so sánh thu nhập. Cần kiểm tra độ nhạy của tỷ số có thu nhập làm mẫu số, chưa đủ bằng chứng để thay 0 bằng trung vị hoặc kết luận rủi ro.

-- U11 · Kiểm tra điểm tín dụng và ranh giới 5 nhóm
-- Sai ranh giới có thể chuyển khách giữa nhóm tốt và nhóm cần xem xét. Đo trên toàn bộ hồ sơ để khách không có giao dịch vẫn được tính.
WITH scored AS (
    SELECT credit_score,
           CASE WHEN credit_score IS NULL THEN '0 Missing'
                WHEN credit_score NOT BETWEEN 300 AND 850 THEN '6 Invalid'
                WHEN credit_score < 580 THEN '1 Poor'
                WHEN credit_score < 670 THEN '2 Fair'
                WHEN credit_score < 740 THEN '3 Good'
                WHEN credit_score < 800 THEN '4 Very Good'
                ELSE '5 Excellent' END AS bucket
    FROM public.users_data
)
SELECT bucket, COUNT(*) AS customers,
       MIN(credit_score) AS observed_min, MAX(credit_score) AS observed_max,
       ROUND(100.0*COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_all
FROM scored GROUP BY bucket ORDER BY bucket;
-- Đối chiếu: Điểm thực tế 480–850. Poor 81, Fair 348, Good 931, Very Good 474, Excellent 166. Tổng 2.000, không có nhóm Missing hoặc Invalid.
-- Xử lý đề xuất: Giữ điểm số gốc, tạo thêm nhóm theo quy tắc này ở bước sau. Tỷ trọng nhóm điểm chưa phải xác suất vỡ nợ hay tỷ lệ nợ xấu.

-- U12 · Tìm lỗi định dạng tọa độ mà không hiển thị vị trí nhà
-- Một ô vĩ độ có thể có giá trị mà vẫn không đọc được như số. Chuyển kiểu cả cột một lần có thể làm truy vấn gặp lỗi.
WITH coords AS (
    SELECT c.field, NULLIF(btrim(c.raw_value),'') AS value
    FROM public.users_data u
    CROSS JOIN LATERAL (VALUES
        ('latitude', u.latitude), ('longitude', u.longitude)
    ) AS c(field, raw_value)
), classified AS (
    SELECT field,
           CASE WHEN value IS NULL THEN 'missing'
                WHEN value ~ '^[+-]?[0-9]+([.][0-9]+)?$' THEN 'numeric'
                WHEN value ~ '^[0-9]+-[A-Za-z]{3}$' THEN 'date_like'
                ELSE 'other' END AS pattern
    FROM coords
)
SELECT field, pattern, COUNT(*) AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY field), 2) AS pct
FROM classified GROUP BY field, pattern ORDER BY field, pattern;
-- Đối chiếu: Vĩ độ có 1.955 chuỗi số (97,75%) và 45 chuỗi giống ngày tháng (2,25%). Kinh độ có 2.000 chuỗi số.
-- Xử lý đề xuất: Không suy ra tọa độ thật từ chuỗi giống ngày hoặc quy lỗi cho một phần mềm khi chưa có lịch sử xử lý. Nếu chưa lấy được bản gốc chính xác, giữ chuỗi nguồn và đánh dấu vĩ độ chưa xác định trong phân tích địa lý.

-- U13 · Kiểm miền tọa độ và mức ảnh hưởng theo cặp
-- Đọc được số chỉ là điều kiện đầu tiên. Muốn biểu diễn vị trí cần cả kinh độ và vĩ độ nằm trong miền hợp lệ.
WITH parsed AS (
    SELECT CASE WHEN btrim(latitude) ~ '^[+-]?[0-9]+([.][0-9]+)?$'
                THEN btrim(latitude)::numeric END AS lat,
           CASE WHEN btrim(longitude) ~ '^[+-]?[0-9]+([.][0-9]+)?$'
                THEN btrim(longitude)::numeric END AS lon
    FROM public.users_data
)
SELECT COUNT(*) FILTER (WHERE lat IS NULL OR lon IS NULL) AS incomplete_pair,
       COUNT(*) FILTER (WHERE lat NOT BETWEEN -90 AND 90) AS bad_lat_range,
       COUNT(*) FILTER (WHERE lon NOT BETWEEN -180 AND 180) AS bad_lon_range,
       COUNT(*) FILTER (WHERE lat BETWEEN -90 AND 90
                         AND lon BETWEEN -180 AND 180) AS usable_pair
FROM parsed;
-- Đối chiếu: 45 cặp thiếu giá trị dùng được. Không có số vượt miền. 1.955 cặp qua kiểm tra hình thức.
-- Xử lý đề xuất: Không loại 45 khách khỏi phân tích chi tiêu và điểm tín dụng. Tọa độ của bảng này là vị trí nơi ở, không dùng làm bằng chứng cho vị trí giao dịch.

-- U14 · Kiểm phân phối số thẻ do hồ sơ khai báo
-- Trước khi so với bảng thẻ, cần biết cột này đang ghi nhận khoảng giá trị nào và có âm, bằng 0 hay trống không.
SELECT num_credit_cards AS reported_count, COUNT(*) AS customers,
       SUM(num_credit_cards) AS reported_cards
FROM public.users_data
GROUP BY num_credit_cards
ORDER BY num_credit_cards;
-- Đối chiếu: Mức khai báo từ 1 đến 9. Tổng 2.000 khách và 6.146 thẻ khai báo. Mức 3 có 449 khách, mức 9 có 3 khách.
-- Xử lý đề xuất: Tổng đúng bằng số dòng bảng thẻ là dấu hiệu quan trọng. Phải so theo ID ở U15 để xem hai cách hiểu “mọi loại thẻ” và “chỉ Credit” cách nhau bao nhiêu.

-- U15 · Đối chiếu cách hiểu số thẻ với cards_data
-- Dictionary mô tả `num_credit_cards` là số thẻ tín dụng. Cần kiểm chứng trước khi dùng làm tiêu chí chọn khách ít dùng Credit.
WITH cards AS (
    SELECT client_id, COUNT(*) AS all_cards,
           COUNT(*) FILTER (WHERE card_type = 'Credit') AS credit_only
    FROM public.cards_data
    GROUP BY client_id
)
SELECT COUNT(*) AS profiles,
       COUNT(*) FILTER (WHERE c.client_id IS NULL) AS no_card_record,
       COUNT(*) FILTER (WHERE u.num_credit_cards = COALESCE(c.all_cards,0)) AS matches_all,
       COUNT(*) FILTER (WHERE u.num_credit_cards = COALESCE(c.credit_only,0)) AS matches_credit,
       COUNT(*) FILTER (WHERE c.credit_only = 0) AS with_cards_but_no_credit
FROM public.users_data u
LEFT JOIN cards c ON c.client_id = u.id;
-- Đối chiếu: Có 2.000 hồ sơ, đều có bản ghi thẻ. Trường khai báo khớp tổng mọi thẻ ở 2.000 người, khớp số thẻ Credit ở 201 người. Kết quả này đối chiếu theo từng khách, không chỉ theo tổng.
-- Xử lý đề xuất: Giữ tên cột nguồn. Trong phân tích, dùng tổng số thẻ mọi loại, tính `credit_card_count` từ bảng thẻ theo `card_type`. Việc sở hữu thẻ trong tệp chưa chứng minh còn hiệu lực.

-- U16 · Kiểm tra độ bao phủ trước khi suy rộng sang hành vi
-- S1 trong đề muốn so sánh chi tiêu của Gen Z. Nếu một nhóm không có lịch sử, bảng xếp hạng chi tiêu giữa các thế hệ sẽ gây hiểu lầm.
WITH seen AS (
    SELECT DISTINCT client_id
    FROM public.transactions_data
)
SELECT CASE WHEN u.birth_year IS NULL THEN 'missing'
            WHEN u.birth_year >= 1997 THEN '1997+'
            ELSE 'before 1997' END AS birth_cohort,
       COUNT(*) AS profiles, COUNT(s.client_id) AS profiles_with_log,
       COUNT(*) - COUNT(s.client_id) AS profiles_without_log,
       ROUND(100.0*COUNT(s.client_id)/COUNT(*), 2) AS coverage_pct
FROM public.users_data u
LEFT JOIN seen s ON u.id = s.client_id
GROUP BY 1 ORDER BY 1;
-- Đối chiếu: Nhóm từ 1997 có 236 hồ sơ và 0 khách có log. Nhóm sinh trước 1997 có 1.764 hồ sơ và 303 khách có log. Toàn danh mục có 303/2.000 = 15,15% hồ sơ xuất hiện trong tệp giao dịch.
-- Xử lý đề xuất: Có thể mô tả hồ sơ nhóm trẻ. Chưa thể đo chi tiêu của họ, không điền chi tiêu bằng 0. Kiểm tra cách lấy mẫu với chủ nguồn. Chi tiết về các dải ID có ở truy vấn 06 của bộ kiểm tra tổng quát.
