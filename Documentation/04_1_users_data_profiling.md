# 4.1 | Khảo sát chất lượng bảng users_data

**Mục tiêu** là xác định trường nào có thể dùng ngay, trường nào phải chuẩn hóa, trường nào cần kiểm chứng thêm và kết luận nào chưa có bằng chứng. Đơn vị quan sát là một hồ sơ khách hàng. Phạm vi gồm 2.000 hồ sơ và 14 cột.

**Kết luận chính.** Bảng đủ dòng và không có ô thiếu theo các phép kiểm tra dưới đây. Ba vấn đề có thể làm sai phân khúc là thời điểm của tuổi, cách hiểu số thẻ và phạm vi khách xuất hiện trong giao dịch. Việc chuẩn hóa định dạng tiền và tọa độ cần được thực hiện riêng ở Phase 05.

## Năm quyết định đã chốt cho users_data

| Trường | Quy tắc áp dụng |
|---|---|
| `current_age` | Giữ nguyên tuổi ghi trên hồ sơ. Không quy đổi, không thêm cột tuổi hoặc nhóm tuổi |
| Tài chính | Chuyển định dạng tiền sang số, giữ nguyên mọi giá trị, kể cả số 0 và ngoại lệ. Tính `debt_to_annual_income = total_debt / yearly_income` theo khách khi thu nhập dương. Hiển thị dạng phần trăm một lần |
| `credit_score` | Giữ điểm gốc và chia 5 nhóm theo U11. Tách riêng điểm thiếu hoặc ngoài miền |
| `num_credit_cards` | Tổng số thẻ mọi loại của khách. Trong kết quả phân tích đặt tên `total_cards`. Đếm riêng Credit từ bảng thẻ |
| Tọa độ | Chuyển riêng từng giá trị hợp lệ sang NUMERIC. Vĩ độ từ −90 đến 90, kinh độ từ −180 đến 180. Để NULL ở trường số không hợp lệ. Giữ chuỗi nguồn và cả 2.000 khách |

[Xem SQL chỉ đọc](../SQL/02_data_profiling/03_users_preview.sql). Tỷ số bằng 1,5 được hiển thị là 150%, nghĩa là tổng nợ bằng 1,5 lần thu nhập năm. Tỷ số này không cho biết số tiền phải trả trong năm. [CFPB định nghĩa DTI](https://www.consumerfinance.gov/ask-cfpb/what-is-a-debt-to-income-ratio-en-1791/) theo khoản phải trả hằng tháng và thu nhập gộp hằng tháng. Không dùng ngưỡng DTI 40% của đề cho tỷ số mới. Không đưa tọa độ nhà vào báo cáo chia sẻ.

## Bắt đầu với bản ngắn

Mở [02_users_simple.sql](../SQL/02_data_profiling/02_users_simple.sql) trong Query Tool của `aurora_bank`. Chọn từng câu rồi nhấn **F5**. Mỗi câu có kết quả đối chiếu ngay bên dưới. Mục tiêu là biết điều gì cần xử lý trước khi dùng từng cột cho KPI. Nếu đã chạy bản đầy đủ, bạn có thể dùng bản ngắn để luyện lại cách đọc SQL.

| Bản ngắn | Câu hỏi | Khi cần đi sâu ở bản đầy đủ |
|---|---|---|
| 01–02 | Đủ hồ sơ chưa, có dòng chứa NULL không? | U01–U03 kiểm từng cột, chuỗi trắng, mã giả thiếu và hồ sơ trùng dù khác ID |
| 03–05 | Giới tính và tuổi ghi nhận có giá trị lạ không? | U04–U06 kiểm cách viết, biên tuổi và phân bố tuổi ghi nhận |
| 06–07 | Tiền có thể chuyển thành số an toàn không? | U07–U10 kiểm tiền âm, tiền lẻ, trung vị, IQR và các cờ trùng nhau |
| 08 | Tọa độ có đúng dạng số không? | U12–U13 kiểm dạng lỗi và phạm vi địa lý |
| 09–10 | Đang đếm đúng chủ thẻ và đúng tập khách có giao dịch chưa? | U11, U14–U16 kiểm nhóm điểm, phân phối thẻ, chủ thẻ và mức bao phủ |

**Lưu ý khi đọc câu 02.** Trong PostgreSQL, `u IS NOT NULL` với cả dòng có nghĩa là mọi trường của dòng đều có giá trị khác NULL. Phủ định toàn biểu thức để tìm dòng có ít nhất một NULL. Viết `u IS NULL` sẽ chỉ tìm dòng có toàn bộ trường NULL. Để biết cột cụ thể bị thiếu bao nhiêu, dùng `COUNT(*) - COUNT(credit_score)` cho cột điểm hoặc chạy U02.

**Lưu ý khi đọc câu 06–07.** Mẫu ở 06 chỉ kiểm dạng số tiền nguyên dương hoặc 0 có ký hiệu `$` như tệp hiện tại. Nếu 02 hoặc 06 khác 0, chuyển sang U07–U08 có xử lý định dạng chi tiết. Không chạy ép kiểu trực tiếp trên dữ liệu chưa xác minh.

## Thực hành bản đầy đủ trong pgAdmin 4

1. Mở **aurora_bank → Query Tool → Open File**. Chọn [02_users_data_profiling.sql](../SQL/02_data_profiling/02_users_data_profiling.sql). Đây là bộ riêng cho 4.1, khác với 17 phép kiểm tra nhập liệu.
2. Bôi đen từ `SELECT` hoặc `WITH` đầu tiên của một câu đến dấu `;` kết thúc. Nhấn **F5**. Với câu có nhiều CTE, chọn cả khối. Mỗi câu độc lập, chỉ đọc, không cần chạy lại các câu trước để tạo bảng tạm.
3. Xem **Data Output**, đọc tên cột rồi đối chiếu phần kết quả bên dưới. Chú ý đơn vị đếm và mẫu số trước khi diễn giải. Không cần gửi thông tin định danh hay địa chỉ khách hàng.
4. Nếu khác mốc, ghi mã truy vấn, số thực tế, chênh lệch và giả thuyết nguyên nhân. Kiểm tra đúng database và phiên bản nguồn trước khi chỉnh quy tắc. Kết quả phù hợp với CSV vẫn có thể cho thấy vấn đề nghiệp vụ.

| Lượt | Truy vấn | Câu hỏi cần trả lời |
|---|---|---|
| A | U01–U03 | Đủ khách, thiếu dữ liệu hay trùng hồ sơ? |
| B | U04–U06 | Thuộc tính nhân khẩu học có nhất quán và đúng thời điểm? |
| C | U07–U10 | Tiền có đọc đúng không và ngoại lệ tập trung ở đâu? |
| D | U11–U14 | Điểm, vị trí và số thẻ có hợp lệ? |
| E | U15–U16 | Khi kiểm tra chéo, chỉ tiêu còn đúng nghĩa không? |

**Cơ sở đối chiếu.** Đã kiểm thử 16 truy vấn trên PostgreSQL 18 tạm với đủ 14 cột của CSV khách hàng theo [DDL dự án](../SQL/01_database_setup/01_create_tables.sql). U15 và U16 dùng các cột liên quan của CSV thẻ và giao dịch. Mốc mong đợi lấy từ bản CSV hiện có, không phải truy vấn trực tiếp vào máy chủ chính. U01–U14 chỉ đọc `public.users_data`. Các nhãn `U` dùng để tra câu SQL, khác với mã câu hỏi kinh doanh `Q`.

> **Quy ước đọc kết quả.** Trong bảng kết quả và lời giải, dấu chấm phân cách hàng nghìn và dấu phẩy là dấu thập phân. Trong mã SQL, phần thập phân dùng dấu chấm. Đơn vị tiền theo giá trị ghi nhận trong tệp, ký hiệu $ chưa đủ để khẳng định đơn vị báo cáo.

## U01 · Kiểm tra đúng database và số khách hàng

**Vì sao kiểm tra?** Mỗi dòng được kỳ vọng là một hồ sơ. Nếu ID thiếu hoặc lặp, số khách và mẫu số phân khúc có thể sai ngay từ đầu.

```sql
SELECT current_database() AS db,
       COUNT(*) AS total_rows,
       COUNT(id) AS non_null_ids,
       COUNT(DISTINCT id) AS distinct_ids,
       COUNT(*) - COUNT(id) AS missing_ids,
       COUNT(id) - COUNT(DISTINCT id) AS duplicate_excess,
       MIN(id) AS min_id, MAX(id) AS max_id
FROM public.users_data;
```

**Đọc SQL.** `COUNT(*)` đếm dòng, `COUNT(id)` bỏ qua NULL, `COUNT(DISTINCT id)` chỉ giữ ID khác nhau. Hiệu hai phép đếm sau là số dòng dư do trùng, khác với số nhóm trùng.

**Kết quả đối chiếu.** `aurora_bank` · 2.000 dòng · 2.000 ID khác nhau · 0 thiếu · 0 dư · ID từ 0 tới 1.999.

**Ví dụ cách đọc.** Nếu bảng có 2.000 dòng nhưng chỉ 1.999 ID phân biệt, hãy xem thêm `missing_ids`. Một NULL và một ID trùng có thể dẫn đến cùng số ID phân biệt nhưng yêu cầu cách xử lý khác nhau.

**Quyết định.** Giữ ID 0. Đây là mã hợp lệ. Khóa chính đã chặn NULL và trùng ID khi nạp. Nếu kết quả lệch, kiểm tra tên database và lịch sử import rồi mới phân tích tiếp.

## U02 · Tìm NULL, chuỗi trắng và khoảng trắng ở cả 14 cột

**Vì sao kiểm tra?** Ô NULL, ô chứa khoảng trắng và mã như N/A có thể làm sai số hồ sơ đủ điều kiện. Số 0 có thể hoàn toàn hợp lệ.

```sql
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
```

**Đọc SQL.** `to_jsonb(u)` biểu diễn một hồ sơ bằng tên cột và giá trị. `jsonb_each_text` trải hồ sơ thành 14 cặp. `LATERAL` áp dụng cho từng hồ sơ. `FILTER` tạo các bộ đếm riêng. `~` là khớp biểu thức chính quy. Mỗi dòng kết quả là một cột, mẫu số mỗi cột là 2.000.

**Kết quả đối chiếu.** 14 dòng kết quả. Cả bốn bộ đếm đều bằng 0 ở mỗi dòng.

**Cách học từng bước.** Hãy tưởng tượng chỉ xét một cột `gender`. `COUNT(*) FILTER (WHERE gender IS NULL)` đếm ô NULL. `COUNT(*) FILTER (WHERE btrim(gender) = '')` đếm chuỗi trống hoặc chỉ có dấu cách. U02 lặp ý tưởng đó cho 14 cột. Trong U02, chuỗi chỉ có khoảng trắng thuộc `blanks` và được loại khỏi `padded`.

**Quyết định.** Không cần điền thiếu. Kiểm tra U07 và U12 vẫn cần thiết vì một chuỗi có nội dung vẫn có thể sai định dạng. Nếu xuất hiện mã giả thiếu, xác nhận ý nghĩa trước khi chuyển thành NULL.

## U03 · Phân biệt trùng hồ sơ và dùng chung địa chỉ

**Vì sao kiểm tra?** Hai ID khác nhau có thể mang cùng nội dung. Một địa chỉ cũng có thể thuộc nhiều người. Xóa nhầm sẽ làm mất khách và giao dịch liên quan.

```sql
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
```

**Đọc SQL.** `WITH` đặt tên cho hai bảng kết quả tạm trong câu truy vấn. Trừ khóa `id` khỏi JSON để so chính xác 13 cột còn lại. `HAVING` lọc sau khi nhóm. `COALESCE` ở đây chỉ biến tổng của tập rỗng thành 0. Kết quả không lộ địa chỉ.

**Kết quả đối chiếu.** Không có cặp hồ sơ trùng cả 13 thuộc tính. Có 1 nhóm địa chỉ sau chuẩn hóa với 2 hồ sơ.

**Phân biệt ba cấp.** U01 kiểm mã khách. Dòng thứ nhất U03 kiểm hồ sơ giống nhau dù khác ID. Dòng thứ hai U03 chỉ kiểm một thuộc tính dùng chung. Ở dòng thứ hai, `groups_found = 1`, `rows_in_groups = 2` không có nghĩa đã tìm được một khách thừa.

**Quyết định.** Giữ cả hai. Chưa chứng minh đây là cùng một người. Phép thử này cũng không phát hiện mọi trường hợp một người có nhiều ID.

## U04 · Kiểm tra nhãn giới tính trước khi phân khúc

**Vì sao kiểm tra?** Nhãn viết hoa hoặc có khoảng trắng khác nhau có thể bị tách thành nhiều nhóm trên Power BI.

```sql
SELECT lower(btrim(gender)) AS normalized_gender,
       COUNT(DISTINCT gender) AS raw_variants,
       COUNT(*) AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM public.users_data
GROUP BY lower(btrim(gender))
ORDER BY customers DESC;
```

**Đọc SQL.** `lower` và `btrim` chuẩn hóa tạm trong truy vấn. `raw_variants` cho biết có bao nhiêu cách viết gốc. `SUM(COUNT(*)) OVER ()` cộng số khách của tất cả nhóm và giữ lại từng dòng kết quả.

**Kết quả đối chiếu.** Female 1.016 người (50,80%) và Male 984 người (49,20%). Mỗi nhóm có một dạng viết.

**Quyết định.** Không cần gộp thêm. Tỷ trọng mô tả tập hồ sơ. Không dùng nó làm tỷ trọng của khách có giao dịch.

## U05 · Kiểm tra miền tuổi, năm sinh và tuổi nghỉ hưu

**Vì sao kiểm tra?** Tuổi phản ánh thông tin ghi trong hồ sơ. Cần phân biệt giá trị không hợp lệ với giá trị hiếm và tuổi nghỉ hưu do khách khai báo.

```sql
SELECT MIN(current_age) AS age_min, MAX(current_age) AS age_max,
       MIN(birth_year) AS year_min, MAX(birth_year) AS year_max,
       MIN(retirement_age) AS retirement_min, MAX(retirement_age) AS retirement_max,
       COUNT(*) FILTER (WHERE birth_month NOT BETWEEN 1 AND 12) AS bad_month,
       COUNT(*) FILTER (WHERE birth_year > 2024 OR current_age < 0
                         OR retirement_age < 0) AS impossible_values,
       COUNT(*) FILTER (WHERE current_age >= 100) AS age_100_plus,
       COUNT(*) FILTER (WHERE current_age >= retirement_age) AS at_or_above_retirement
FROM public.users_data;
```

**Đọc SQL.** `MIN` và `MAX` cho biết biên. `BETWEEN` tính cả hai đầu. Tách tuổi từ 100 để rà soát, không đặt đây là ngưỡng loại. Năm 2024 là năm cuối của log, tránh dùng năm máy tính hiện tại.

**Kết quả đối chiếu.** Tuổi 18–101, năm sinh 1918–2002, tuổi nghỉ hưu 50–79. Không có tháng sai hoặc giá trị vi phạm các điều kiện trên. 1 khách từ 100 tuổi và 302 người đạt hoặc vượt tuổi nghỉ hưu khai báo.

**Quyết định.** Giữ khách 101 tuổi để xác minh. Chưa có cờ tình trạng việc làm nên 302 trường hợp không tương đương 302 người đã nghỉ hưu.

## U06 · Phân bố tuổi ghi nhận trong hồ sơ

**Vì sao kiểm tra?** Xem các giá trị tuổi xuất hiện trong tệp và số hồ sơ tương ứng. Nguồn không nêu ngày ghi nhận tuổi.

```sql
SELECT current_age, COUNT(*) AS customers
FROM public.users_data
GROUP BY current_age
ORDER BY current_age;
```

**Đọc SQL.** Mỗi dòng là một giá trị tuổi có trong dữ liệu. Tổng số khách qua các dòng phải bằng 2.000.

**Kết quả đối chiếu.** Có 80 giá trị tuổi khác nhau từ 18 đến 101.

**Quyết định.** Giữ nguyên `current_age`. Báo cáo dùng nhãn “Tuổi ghi nhận trong hồ sơ”.

## U07 · Kiểm tra định dạng ba cột tiền trước khi ép kiểu

**Vì sao kiểm tra?** Ba cột tiền trong bảng đang là TEXT. So sánh hoặc sắp xếp dạng chuỗi sẽ không cho thứ tự tiền tệ đáng tin cậy. Ép kiểu trực tiếp khi còn dấu $ sẽ báo lỗi.

```sql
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
```

**Đọc SQL.** `VALUES` chuyển ba cột thành ba dòng cho mỗi khách để dùng chung một phép kiểm. `^` và `$` neo hai đầu chuỗi. `[$]` khớp ký hiệu đô la, phần sau cho phép dấu, chữ số và tối đa hai số lẻ. Quy tắc áp dụng cho định dạng tệp hiện tại.

**Kết quả đối chiếu.** Mỗi trường có 2.000 chuỗi bắt đầu bằng `$`, không trường nào cần kiểm tra thêm theo mẫu trên.

**Quyết định.** Có thể đề xuất chuyển sang NUMERIC ở Phase 05 sau khi xác nhận đơn vị. Nếu `needs_review > 0`, xem lại quy tắc trước khi diễn giải U08–U10. Không xóa mọi ký tự ngoài chữ số vì có thể mất dấu âm và phần lẻ.

## U08 · Đọc phân phối thu nhập và nợ sau khi chuyển kiểu thử

**Vì sao kiểm tra?** Kiểm tra số âm, số 0 và khoảng giá trị trước khi tính trung bình hoặc tỷ số. Số nợ bằng 0 và ô nợ trống có ý nghĩa khác nhau.

```sql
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
```

**Đọc SQL.** `CASE` chỉ ép kiểu khi chuỗi đạt mẫu. `substr(..., 2)` bỏ ký hiệu đầu. `::numeric` chuyển kiểu trong kết quả. `COUNT(val)` đếm giá trị chuyển được. `percentile_cont(0.5)` cho trung vị, có thể nội suy giữa hai quan sát.

**Kết quả đối chiếu.** Cả ba trường có 2.000 số hợp lệ, không có số âm. Thu nhập năm thấp nhất là 1, bình quân 45.715,88 và trung vị 40.744,50. Có 15 giá trị thu nhập bình quân đầu người bằng 0 và 102 hồ sơ nợ bằng 0.

| Trường | Nhỏ nhất | Trung vị | Bình quân | Lớn nhất | Số 0 |
|---|---:|---:|---:|---:|---:|
| per_capita_income | 0 | 20.581 | 23.141,93 | 163.145 | 15 |
| yearly_income | 1 | 40.744,5 | 45.715,88 | 307.018 | 0 |
| total_debt | 0 | 58.251 | 63.709,69 | 516.263 | 102 |

Bình quân thu nhập năm cao hơn trung vị. Kiểm tra đuôi trên ở U09 trước khi chọn một con số để mô tả khách hàng điển hình. Nếu `valid_n` dưới 2.000, bình quân chỉ phản ánh phần chuyển kiểu được.

**Quyết định.** Giữ các số 0. Kiểm tra nhóm thu nhập cực thấp với U09–U10. Không dùng `per_capita_income` thay cho `yearly_income`. Không diễn giải tổng nợ chia thu nhập năm thành DTI tháng.

## U09 · Dùng IQR để tìm các giá trị cần rà soát

**Vì sao kiểm tra?** Số tiền có thể hợp lệ về định dạng nhưng lớn hoặc nhỏ khác thường so với phần còn lại. Đây là bước chọn hồ sơ để xem xét trước khi phân khúc.

```sql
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
```

**Đọc SQL.** `Q1` và `Q3` là phân vị 25% và 75%. Khoảng tứ phân vị `IQR = Q3 − Q1`. Hai ngưỡng dùng hệ số 1,5 để sàng lọc khám phá. Mỗi cột có cặp ngưỡng riêng.

**Kết quả đối chiếu.** Thu nhập năm có Q1 = 32.818,5 và Q3 = 52.698,5. IQR = 19.880. Dưới 2.998,5 có 15 hồ sơ, trên 82.518,5 có 103 hồ sơ. Tổng nợ có 51 hồ sơ vượt ngưỡng trên 186.696,125.

| Trường | Ngưỡng dưới | Ngưỡng trên | Dưới ngưỡng | Trên ngưỡng |
|---|---:|---:|---:|---:|
| per_capita_income | 2.632,25 | 40.478,25 | 15 | 108 |
| yearly_income | 2.998,5 | 82.518,5 | 15 | 103 |
| total_debt | −73.638,875 | 186.696,125 | 0 | 51 |

Ngưỡng dưới âm của nợ là kết quả số học của IQR. Quy tắc nghiệp vụ về số âm vẫn phải kiểm riêng ở U08. Mốc IQR thu nhập cao cũng khác với tiêu chí top 10% thu nhập dành cho VIP Care.

**Quyết định.** IQR chỉ dùng mô tả. Giữ nguyên mọi giá trị tài chính và toàn bộ hồ sơ. Các cờ giữa các cột có thể trùng khách. Không cộng chúng để suy ra số người bất thường.

## U10 · Kiểm tra các dấu hiệu tài chính có cùng xuất hiện không

**Vì sao kiểm tra?** U08 và U09 đều cho ra con số 15. Hai nhóm bằng số lượng chưa chắc cùng người. Cần kiểm tra trên từng hồ sơ.

```sql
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
```

**Đọc SQL.** CTE `q` trả một cặp ngưỡng, `CROSS JOIN` gắn cặp đó vào từng khách. Hai biểu thức điều kiện tạo nhóm đúng/sai. `GROUP BY 1, 2` nhóm theo hai cột đầu. Nếu có NULL do không ép được kiểu, phải xử lý riêng.

**Kết quả đối chiếu.** Cả 15 người có thu nhập năm dưới ngưỡng IQR đều có thu nhập bình quân đầu người bằng 0. Trong số này 11 người có nợ dương và 4 người nợ bằng 0. 1.985 khách còn lại không có cả hai dấu hiệu.

| low_income | zero_per_capita | Số khách | Nợ dương | Nợ bằng 0 |
|---|---|---:|---:|---:|
| true | true | 15 | 11 | 4 |
| false | false | 1.985 | 1.887 | 98 |

Hai tổ hợp còn lại không có dòng vì không có hồ sơ tương ứng. Nếu U10 cho ra nhóm `true / false`, chỉ một phần dấu hiệu trùng nhau. Không suy ra thu nhập thấp gây ra nợ.

**Quyết định.** Kiểm tra định nghĩa hai cột, đơn vị và mã thay cho thiếu. Giữ nguyên số liệu khi so sánh thu nhập. Cần kiểm tra độ nhạy của tỷ số có thu nhập làm mẫu số, chưa đủ bằng chứng để thay 0 bằng trung vị hoặc kết luận rủi ro.

## U11 · Kiểm tra điểm tín dụng và ranh giới 5 nhóm

**Vì sao kiểm tra?** Sai ranh giới có thể chuyển khách giữa nhóm tốt và nhóm cần xem xét. Đo trên toàn bộ hồ sơ để khách không có giao dịch vẫn được tính.

```sql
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
```

**Đọc SQL.** `CASE` dừng ở điều kiện đúng đầu tiên. Kiểm thiếu và ngoài miền trước khi phân nhóm. Các mốc 580, 670, 740, 800 thuộc nhóm kế tiếp theo Q3. Cột min/max là giá trị quan sát, có thể khác biên quy định.

**Kết quả đối chiếu.** Điểm thực tế 480–850. Poor 81, Fair 348, Good 931, Very Good 474, Excellent 166. Tổng 2.000, không có nhóm Missing hoặc Invalid.

| Điểm theo Q3 | Nhóm | Số khách | Tỷ trọng |
|---|---|---:|---:|
| 300–579 | Poor | 81 | 4,05% |
| 580–669 | Fair | 348 | 17,40% |
| 670–739 | Good | 931 | 46,55% |
| 740–799 | Very Good | 474 | 23,70% |
| 800–850 | Excellent | 166 | 8,30% |

Nếu thử tiêu chí từ 740, mẫu ban đầu có 640 hồ sơ. Muốn xét ít dùng Credit phải kiểm xem họ có sở hữu Credit và có lịch sử đủ theo dõi hay không.

**Quyết định.** Giữ điểm số gốc, tạo thêm nhóm theo quy tắc này ở bước sau. Tỷ trọng nhóm điểm chưa phải xác suất vỡ nợ hay tỷ lệ nợ xấu.

## U12 · Tìm lỗi định dạng tọa độ mà không hiển thị vị trí nhà

**Vì sao kiểm tra?** Một ô vĩ độ có thể có giá trị mà vẫn không đọc được như số. Chuyển kiểu cả cột một lần có thể làm truy vấn gặp lỗi.

```sql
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
```

**Đọc SQL.** Biểu thức đầu kiểm số có dấu tùy chọn, biểu thức sau tìm dạng chữ số, dấu gạch và ba chữ cái. `PARTITION BY field` lấy mẫu số riêng của từng cột, tránh chia trên 4.000 ô.

**Kết quả đối chiếu.** Vĩ độ có 1.955 chuỗi số (97,75%) và 45 chuỗi giống ngày tháng (2,25%). Kinh độ có 2.000 chuỗi số.

**Quyết định.** Không suy ra tọa độ thật từ chuỗi giống ngày hoặc quy lỗi cho một phần mềm khi chưa có lịch sử xử lý. Nếu chưa lấy được bản gốc chính xác, giữ chuỗi nguồn và đánh dấu vĩ độ chưa xác định trong phân tích địa lý.

## U13 · Kiểm miền tọa độ và mức ảnh hưởng theo cặp

**Vì sao kiểm tra?** Đọc được số chỉ là điều kiện đầu tiên. Muốn biểu diễn vị trí cần cả kinh độ và vĩ độ nằm trong miền hợp lệ.

```sql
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
```

**Đọc SQL.** `CASE` không chuyển chuỗi sai thành số. Kết quả NULL không được tính là vượt miền nên phải có cột `incomplete_pair` riêng.

**Kết quả đối chiếu.** 45 cặp thiếu giá trị dùng được. Không có số vượt miền. 1.955 cặp qua kiểm tra hình thức.

**Quyết định.** Không loại 45 khách khỏi phân tích chi tiêu và điểm tín dụng. Tọa độ của bảng này là vị trí nơi ở, không dùng làm bằng chứng cho vị trí giao dịch.

## U14 · Kiểm phân phối số thẻ do hồ sơ khai báo

**Vì sao kiểm tra?** Trước khi so với bảng thẻ, cần biết cột này đang ghi nhận khoảng giá trị nào và có âm, bằng 0 hay trống không.

```sql
SELECT num_credit_cards AS reported_count, COUNT(*) AS customers,
       SUM(num_credit_cards) AS reported_cards
FROM public.users_data
GROUP BY num_credit_cards
ORDER BY num_credit_cards;
```

**Đọc SQL.** Một dòng là một mức số thẻ. `COUNT(*)` đếm khách. `SUM(num_credit_cards)` là tổng số thẻ được khai báo của nhóm. Kiểm tổng hai cột trên toàn bảng kết quả.

**Kết quả đối chiếu.** Mức khai báo từ 1 đến 9. Tổng 2.000 khách và 6.146 thẻ khai báo. Mức 3 có 449 khách, mức 9 có 3 khách.

**Quyết định.** Tổng đúng bằng số dòng bảng thẻ là dấu hiệu quan trọng. Phải so theo ID ở U15 để xem hai cách hiểu “mọi loại thẻ” và “chỉ Credit” cách nhau bao nhiêu.

## U15 · Đối chiếu cách hiểu số thẻ với cards_data

**Vì sao kiểm tra?** Dictionary mô tả `num_credit_cards` là số thẻ tín dụng. Cần kiểm chứng trước khi dùng làm tiêu chí chọn khách ít dùng Credit.

```sql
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
```

**Đọc SQL.** Gom thẻ theo chủ trước để mỗi khách chỉ có một dòng khi ghép. `LEFT JOIN` giữ cả khách không có bản ghi thẻ. So riêng từng giả thuyết, hai bộ đếm khớp có thể giao nhau.

**Kết quả đối chiếu.** Có 2.000 hồ sơ, đều có bản ghi thẻ. Trường khai báo khớp tổng mọi thẻ ở 2.000 người, khớp số thẻ Credit ở 201 người. Kết quả này đối chiếu theo từng khách, không chỉ theo tổng.

**Điểm dễ làm sai quyết định.** Có 687 khách sở hữu thẻ nhưng không có thẻ loại Credit trong danh mục. Nếu dùng `num_credit_cards > 0` để chọn người có Credit sẽ đưa nhầm cả 687 khách vào nhóm. Cần tách nhu cầu mở thẻ mới khỏi nhu cầu khuyến khích dùng thẻ đang sở hữu.

**Quyết định.** Giữ tên cột nguồn. Trong phân tích, dùng tổng số thẻ mọi loại, tính `credit_card_count` từ bảng thẻ theo `card_type`. Việc sở hữu thẻ trong tệp chưa chứng minh còn hiệu lực.

## U16 · Kiểm tra độ bao phủ trước khi suy rộng sang hành vi

**Vì sao kiểm tra?** S1 trong đề muốn so sánh chi tiêu của Gen Z. Nếu một nhóm không có lịch sử, bảng xếp hạng chi tiêu giữa các thế hệ sẽ gây hiểu lầm.

```sql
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
```

**Đọc SQL.** `DISTINCT client_id` trước khi ghép tránh nhân hồ sơ theo số giao dịch. `COUNT(*)` đếm toàn bộ hồ sơ nhóm, `COUNT(s.client_id)` chỉ đếm khách ghép được. Mốc 1997 là giả định thử, chưa phải quy tắc cố định của ngân hàng.

**Kết quả đối chiếu.** Nhóm từ 1997 có 236 hồ sơ và 0 khách có log. Nhóm sinh trước 1997 có 1.764 hồ sơ và 303 khách có log. Toàn danh mục có 303/2.000 = 15,15% hồ sơ xuất hiện trong tệp giao dịch.

| Nhóm năm sinh | Hồ sơ | Có log | Không thấy log | Tỷ lệ có log |
|---|---:|---:|---:|---:|
| Từ 1997 | 236 | 0 | 236 | 0% |
| Trước 1997 | 1.764 | 303 | 1.461 | 17,18% |

Truy vấn này chỉ kiểm sự hiện diện của ít nhất một lượt, gồm cả lỗi và hoàn tiền. Muốn xét có chi hợp lệ phải thêm điều kiện vào CTE và đặt lại tên chỉ tiêu.

**Quyết định.** Có thể mô tả hồ sơ nhóm trẻ. Chưa thể đo chi tiêu của họ, không điền chi tiêu bằng 0. Kiểm tra cách lấy mẫu với chủ nguồn. Chi tiết về các dải ID có ở truy vấn 06 của bộ kiểm tra tổng quát.

## Chốt 4.1 trước khi kiểm tra bảng thẻ

Các mốc dưới đây được tính lại từ CSV gốc, gồm cả phép đối chiếu bổ sung giữa ba bảng. Phạm vi giao dịch là 01/01/2022–31/10/2024. Mỗi số lượng khách đếm theo ID riêng biệt. “Có log” nghĩa là thấy ít nhất một lượt, kể cả lượt lỗi. “Có chi Credit” nghĩa là thấy khoản dương không ghi lỗi trên thẻ Credit. Cả hai đều chưa chứng minh đủ lịch sử.

### Ba quyết định có thể thay đổi kết quả dự án

| Câu hỏi | Kết quả đối chiếu | Quyết định đề xuất |
|---|---|---|
| Chọn ai để xem xét VIP Care? | Top 10% theo thu nhập năm trên 2.000 hồ sơ gồm 200 khách. Mức thấp nhất trong nhóm là 68.767 theo đơn vị tệp, không đồng hạng ở ranh giới. Chỉ 23 người có log (11,5%) | Xếp hạng trước khi ghép giao dịch. Giữ 177 người thiếu lịch sử ở nhóm “chưa đánh giá được”. Với 23 người còn lại, kiểm tra đủ tháng trước khi đánh giá ổn định. Thu nhập không xác nhận tài sản ròng |
| Ai có điểm tốt và ít dùng Credit? | Thử mốc ≥740 được 640 khách. Trong đó 454 người sở hữu Credit theo danh mục, 71 người có log bất kỳ và 67 người có chi Credit. Các tập này thu hẹp lần lượt | Trong 454 chủ thẻ, 383 người thiếu log hoàn toàn. Bốn người có log nhưng chưa thấy chi Credit cần kiểm tra hiệu lực thẻ. Chưa thể gọi cả 383 người hay 4 người là ít dùng. Phải xét tần suất của cả 67 người đã chi |
| Dùng tuổi nào? | Nguồn không xác nhận ngày ghi nhận | Chỉ dùng giá trị gốc của `current_age` |

### Việc chuyển sang 4.2

1. **Xác định chủ thẻ.** Đối chiếu tổng số thẻ theo khách với 6.146 mã thẻ. Dùng loại thẻ để tách 1.313 chủ thẻ Credit và 687 khách chỉ có loại khác. Khi ghép, tổng số hồ sơ vẫn là 2.000.
2. **Xác định hiệu lực.** Kiểm tra tháng mở, tháng hết hạn, số lần phát hành và khả năng cấp lại. Kiểm riêng 4 khách điểm từ 740 có thẻ Credit và có log nhưng không thấy chi Credit. Nếu chưa rõ hiệu lực, ghi “chưa xác định”.
3. **Xác định mẫu số hạn mức.** Xác minh 26 thẻ Credit có hạn mức ghi nhận bằng 0. Kiểm tra hạn mức được cấp theo thẻ hay dùng chung theo tài khoản. Chưa tính Q8 cho khách có mẫu số bằng 0 hoặc chưa xác định.

### Những thông tin chỉ chủ nguồn có thể xác nhận

- Điều kiện trích xuất log và khoảng thời gian được theo dõi đủ cho từng khách. Không suy rộng 303 khách có log ra 2.000 hồ sơ.
- Thời điểm cập nhật thu nhập, tổng nợ, điểm và tuổi. Không suy ra thời điểm cập nhật trường tài chính từ tuổi.
- Đơn vị tiền và ý nghĩa số 0 ở thu nhập bình quân đầu người. Cả 15 hồ sơ thu nhập thấp theo IQR có giá trị này bằng 0 và đều vắng trong log. Không quy sự vắng mặt đó cho thu nhập.

Trong khi chờ xác minh, vẫn có thể tiếp tục 4.2. Giữ nguyên nguồn, chưa xóa hồ sơ, điền thiếu hoặc cắt ngoại lệ.

## Những việc chuyển sang Phase 05

| Ưu tiên | Bằng chứng | Quyết định đề xuất | Kiểm tra sau xử lý |
|---|---|---|---|
| U06 | Ngày chốt tuổi chưa rõ | Giữ nguyên current_age | 2.000 giá trị bằng nguồn, không thêm trường tuổi |
| Cao · U15 | Cột số thẻ không thể hiện riêng Credit | Tính lại từ loại thẻ khi phân tích sở hữu | Đủ 2.000 hồ sơ sau ghép, không biến 687 khách không có Credit thành khách ít dùng Credit |
| Cao · U16 | Nhóm sinh từ 1997 không có log | Tách tập hồ sơ khỏi tập giao dịch. Yêu cầu nguồn bổ sung nếu cần so hành vi Gen Z | Không gán chi tiêu 0 khi chưa đủ bằng chứng |
| U07–U10 | Tiền là chuỗi | Đổi kiểu, giữ giá trị gốc, tính tổng nợ / thu nhập năm | Kiểm 2.000 giá trị mỗi trường và giữ số 0, các biên |
| U12–U13 | 45 vĩ độ không đọc được như số | Chuyển từng tọa độ hợp lệ sang số | 1.955 vĩ độ, 2.000 kinh độ hợp lệ, 2.000 hồ sơ |
| Giữ nguyên · U01–U05, U11 | Không thiếu ID, không trùng toàn bộ hồ sơ, không có điểm ngoài miền | Không xóa khách cùng địa chỉ, chưa cần điền thiếu hoặc sửa điểm | Đối chiếu số khách và tổng nhóm điểm |

**Tự kiểm tra trước khi đi tiếp**

- [ ] Giải thích được vì sao 14 cột không có NULL mà vẫn có 45 tọa độ cần kiểm tra.
- [x] Dùng tuổi gốc, không suy diễn thời điểm cập nhật thu nhập.
- [ ] Phân biệt cờ IQR, số 0 và lỗi dữ liệu. Đọc được hai nhóm kết quả U10.
- [ ] Xác định đúng nguồn đếm chủ thẻ Credit và mẫu số phân khúc có giao dịch.
- [ ] Ghi lại mọi chênh lệch với kết quả tham chiếu trước khi sang 4.2. Chưa thay đổi dữ liệu ở 4.1.

Đối chiếu với [dictionary khách hàng](../Raw%20data/users_data.xlsx%20-%20dictionary.csv), [bảng kiểm tra tổng quát](../SQL/02_data_profiling/01_profile_aurora.sql) và [bài toán kinh doanh](01_business_understanding.md).
