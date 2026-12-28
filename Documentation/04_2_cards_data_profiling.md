# 4.2 | Khảo sát chất lượng bảng cards_data

**Mục tiêu** là xác định cách đếm đúng thẻ và chủ thẻ, kiểm tra độ tin cậy của hạn mức, ngày hiệu lực và năm đổi PIN trước khi phân tích sử dụng thẻ. Giữ nguyên dữ liệu trong giai đoạn này.

## Cách thực hành

1. Trong pgAdmin 4, mở **aurora_bank → Query Tool → Open File** và chọn [04_cards_data_profiling.sql](../SQL/02_data_profiling/04_cards_data_profiling.sql).
2. Bôi đen một câu từ `SELECT` hoặc `WITH` tới dấu chấm phẩy rồi nhấn **F5**. Mỗi câu độc lập. Với C08, C10 và C12–C15, nhớ chọn cả khối `WITH` và câu `SELECT` cuối.
3. Đọc cột kết quả theo đúng đơn vị. Kiểm tra C02 và C06 trước các câu chuyển kiểu. C14 dùng định dạng giao dịch đã kiểm ở bước nhập. Nếu dữ liệu khác bản đã kiểm, dừng riêng phần phụ thuộc, xác định nguyên nhân trước khi ép kiểu.
4. Ghi lại số thực tế, chênh lệch, giải thích có thể có và phương án cho Phase 05. Chỉ chia sẻ số tổng hợp, giữ kín số thẻ, CVV và thông tin cá nhân.

| Lượt học | Câu | Câu hỏi cần trả lời |
|---|---|---|
| 1 · Hồ sơ thẻ | C01–C05 | Mỗi dòng là gì? Đếm thẻ, chủ thẻ, thương hiệu và số lần phát hành thế nào? |
| 2 · Hạn mức | C06–C08 | Đọc được dạng tiền chưa? Mẫu số bằng 0 ảnh hưởng bao nhiêu khách? |
| 3 · Thời gian | C09–C11 | Tháng mở, tháng hết hạn và năm đổi PIN có mâu thuẫn không? |
| 4 · Kiểm tra chéo | C12–C15 | Thẻ nào thiếu log và điều gì ngăn ta kết luận về hành vi? |

**Cơ sở đối chiếu.** Đã chạy 15 truy vấn chỉ đọc trên PostgreSQL 18 tạm theo [cấu trúc bảng đã tạo](../SQL/01_database_setup/01_create_tables.sql). Đối chiếu với bốn CSV của dự án và [dictionary thẻ](../Raw%20data/cards_data.xlsx%20-%20dictionary.csv). Bản thử che số thẻ, CVV, địa chỉ và tọa độ nhà, giữ quan hệ trùng số thẻ. Đã kiểm tra riêng số lượng thiếu và trùng trên CSV gốc ở mức tổng hợp. Chưa kiểm tra trực tiếp database chính thức. Mốc phân tích là tháng 10/2024, tương ứng tháng cuối có log.

**Đọc SQL cơ bản.** `COUNT(*)` đếm dòng, `COUNT(cột)` bỏ NULL, `COUNT(DISTINCT cột)` đếm giá trị khác nhau. `WHERE` giới hạn toàn bộ tập dữ liệu. `FILTER` chỉ giới hạn phép tính đứng trước nó. `WITH` đặt tên cho kết quả trung gian của một câu SQL. Các truy vấn chủ yếu gom dữ liệu trước khi ghép để giữ đúng cấp đếm.

## C01 · Đếm thẻ và chủ thẻ

**Vì sao kiểm tra?** Xác định đơn vị quan sát. Một khách có thể sở hữu nhiều thẻ.

```sql
SELECT COUNT(*) AS cards,
       COUNT(DISTINCT client_id) AS owners,
       COUNT(*) - COUNT(DISTINCT card_number) AS missing_or_repeated_numbers
FROM public.cards_data;
```

**Cách đọc.** COUNT(*) đếm dòng. COUNT(DISTINCT ...) đếm giá trị khác nhau và khác NULL. Cột cuối chỉ trả về số dòng dư do thiếu hoặc lặp số thẻ, không hiển thị số thẻ.

**Kết quả đối chiếu.** 6.146 mã thẻ, 2.000 chủ thẻ, 0 dòng dư do số thẻ NULL hoặc trùng.

**Quyết định đề xuất.** Dùng id để đếm và ghép thẻ, client_id để đếm người. Nếu cột cuối khác 0, kiểm tra thiếu trước khi kết luận trùng.

## C02 · Phát hiện hồ sơ thiếu thông tin

**Vì sao kiểm tra?** Thiếu tháng mở hoặc tháng hết hạn ảnh hưởng đánh giá vòng đời. Thiếu hạn mức ảnh hưởng mẫu số Q8.

```sql
SELECT COUNT(*) - COUNT(client_id) AS missing_owner,
       COUNT(*) - COUNT(NULLIF(TRIM(card_type), '')) AS missing_type,
       COUNT(*) - COUNT(NULLIF(TRIM(card_brand), '')) AS missing_brand,
       COUNT(*) - COUNT(NULLIF(TRIM(card_number), '')) AS missing_number,
       COUNT(*) - COUNT(NULLIF(TRIM(cvv), '')) AS missing_cvv,
       COUNT(*) - COUNT(has_chip) AS missing_chip,
       COUNT(*) - COUNT(num_cards_issued) AS missing_issued,
       COUNT(*) - COUNT(NULLIF(TRIM(credit_limit), '')) AS missing_limit,
       COUNT(*) - COUNT(NULLIF(TRIM(acct_open_date), '')) AS missing_open,
       COUNT(*) - COUNT(NULLIF(TRIM(expires), '')) AS missing_expiry,
       COUNT(*) - COUNT(year_pin_last_changed) AS missing_pin_year
FROM public.cards_data;
```

**Cách đọc.** TRIM bỏ dấu cách hai đầu. NULLIF(..., '') coi chuỗi rỗng là NULL khi đếm. Lấy số dòng trừ số giá trị có dữ liệu. Với số và boolean, dùng COUNT(cột) trực tiếp. Khóa chính id đã bắt buộc có giá trị.

**Kết quả đối chiếu.** Cả 11 bộ đếm bằng 0. Kiểm tra này bao gồm NULL và chuỗi rỗng sau khi bỏ dấu cách thông thường.

**Quyết định đề xuất.** Không cần điền thiếu. Phân biệt NULL với 0 và false. Một trường đầy đủ vẫn có thể sai ý nghĩa.

## C03 · Đối chiếu loại thẻ, số chủ thẻ và chip

**Vì sao kiểm tra?** Xác định tập thẻ Credit cho phân tích hạn mức. Phân biệt thẻ có chip với giao dịch dùng chip.

```sql
SELECT card_type,
       COUNT(*) AS cards,
       COUNT(DISTINCT client_id) AS owners,
       COUNT(*) FILTER (WHERE has_chip) AS with_chip,
       COUNT(*) FILTER (WHERE NOT has_chip) AS without_chip
FROM public.cards_data
GROUP BY card_type
ORDER BY cards DESC;
```

**Cách đọc.** GROUP BY tạo một dòng mỗi loại thẻ. FILTER chỉ đặt điều kiện cho một phép đếm. Khi C02 không thiếu has_chip, hai cột cuối phải cộng bằng số thẻ của nhóm.

**Kết quả đối chiếu.** Debit 3.511 thẻ, Credit 2.057, Debit (Prepaid) 578. Tổng 5.500 thẻ có chip, 646 thẻ không có chip. Có 1.313 người sở hữu Credit.

| Loại | Số thẻ | Chủ thẻ riêng từng loại | Có chip | Không chip |
|---|---:|---:|---:|---:|
| Debit | 3.511 | 1.702 | 3.141 | 370 |
| Credit | 2.057 | 1.313 | 1.842 | 215 |
| Debit (Prepaid) | 578 | 509 | 517 | 61 |

**Tự kiểm tra.** Vì sao 1.702 + 1.313 + 509 lớn hơn 2.000? Một người có thể sở hữu nhiều loại thẻ. Tỷ trọng thẻ Credit là 2.057 / 6.146 ≈ 33,47%. Tỷ lệ khách sở hữu Credit là 1.313 / 2.000 = 65,65%. Hai số trả lời hai câu hỏi khác nhau.

**Quyết định đề xuất.** Giữ đúng ba nhãn. Lọc card_type = 'Credit' khi tính Q8. Dùng transactions_data.use_chip nếu câu hỏi là khách đã giao dịch qua kênh nào.

## C04 · Đối chiếu cơ cấu thương hiệu cho Q4

**Vì sao kiểm tra?** Đội đối tác cần số thẻ của từng thương hiệu và tỷ trọng trên danh mục. Kiểm tra nhãn lạ hoặc nhãn bị tách nhóm.

```sql
SELECT card_brand, COUNT(*) AS cards,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_cards
FROM public.cards_data
GROUP BY card_brand
ORDER BY cards DESC;
```

**Cách đọc.** COUNT(*) đếm thẻ từng hãng. SUM(COUNT(*)) OVER () cộng bốn dòng sau khi nhóm thành mẫu số chung. 100.0 giúp giữ phần lẻ trước khi làm tròn. Có thể bỏ cột phần trăm khi mới tập đọc.

**Kết quả đối chiếu.** Mastercard 3.209 (52,21%), Visa 2.326 (37,85%), Amex 402 (6,54%), Discover 209 (3,40%).

**Quyết định đề xuất.** Dùng 6.146 mã thẻ làm mẫu số. Đây là cơ cấu danh mục được ghi nhận. Nếu ghép với log trước khi đếm, thẻ không có log có thể mất và thẻ nhiều lượt có thể bị đếm lặp.

## C05 · Hiểu trường num_cards_issued

**Vì sao kiểm tra?** Dictionary mô tả số thẻ đã phát hành cho cùng tài khoản. Có thể sử dụng trường này để tính số thẻ sở hữu không?

```sql
SELECT num_cards_issued,
       COUNT(*) AS card_rows,
       SUM(num_cards_issued) AS sum_issued
FROM public.cards_data
GROUP BY num_cards_issued
ORDER BY num_cards_issued;
```

**Cách đọc.** Một dòng kết quả tương ứng một mức khai báo. So số dòng với tổng giá trị của nhóm. Ví dụ, nhóm ghi 2 có 2.972 dòng và tổng 5.944.

**Kết quả đối chiếu.** Các mức 1, 2 và 3 có lần lượt 3.114, 2.972 và 60 mã thẻ. Tổng cột card_rows là 6.146, tổng cột sum_issued là 9.238.

**Ba trường dễ nhầm**

| Trường | Câu hỏi trả lời được |
|---|---|
| `users_data.num_credit_cards` | Khách sở hữu tổng cộng bao nhiêu thẻ mọi loại theo quy ước đã kiểm chứng ở 4.1? |
| `cards_data.id` | Trong tệp có bao nhiêu mã thẻ? |
| `cards_data.num_cards_issued` | Mỗi dòng ghi nhận mức phát hành nào theo định nghĩa của bên cấp dữ liệu? |

**Quyết định đề xuất.** Đếm số thẻ từ id. Giữ num_cards_issued theo tên nguồn. Thiếu khóa tài khoản và lịch sử phát hành để suy ra số tài khoản, số lần gia hạn hoặc thẻ thay thế.

## C06 · Kiểm tra chuỗi tiền và tháng trước khi chuyển kiểu

**Vì sao kiểm tra?** Các trường này đang là TEXT. Ép kiểu khi chuỗi sai có thể làm truy vấn dừng hoặc cho kết quả khác mong muốn.

```sql
SELECT COUNT(*) FILTER (WHERE credit_limit !~ '^[$][0-9]+$') AS bad_limit,
       COUNT(*) FILTER (WHERE acct_open_date !~
         '^(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)-[0-9]{2}$') AS bad_open,
       COUNT(*) FILTER (WHERE expires !~
         '^(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)-[0-9]{2}$') AS bad_expiry
FROM public.cards_data;
```

**Cách đọc.** !~ nghĩa là không khớp mẫu. Hạn mức cần có ký hiệu $ rồi các chữ số. Hai cột tháng phải có tên tháng tiếng Anh viết tắt, dấu gạch và hai chữ số. NULL được kiểm riêng ở C02.

**Kết quả đối chiếu.** Ba kết quả đều bằng 0 trên bản CSV hiện tại.

**Quyết định đề xuất.** Chỉ chạy các phép ép kiểu trực tiếp phía sau khi C02 và C06 đã đạt ở các trường liên quan. Mẫu tiền dành cho bản hiện tại. Nếu xuất hiện số âm hoặc số lẻ ở bản mới, kiểm tra nguồn trước khi đổi quy tắc.

## C07 · Kiểm tra hạn mức theo loại thẻ

**Vì sao kiểm tra?** Kiểm xem sản phẩm nào có hạn mức và 0 nằm ở nhóm nào. Cột có tên credit_limit nhưng các loại Debit cũng chứa giá trị.

```sql
SELECT card_type, COUNT(*) AS cards,
       MIN(SUBSTR(credit_limit, 2)::numeric) AS min_limit,
       MAX(SUBSTR(credit_limit, 2)::numeric) AS max_limit,
       COUNT(*) FILTER (WHERE SUBSTR(credit_limit, 2)::numeric = 0) AS zero_limit
FROM public.cards_data
GROUP BY card_type
ORDER BY card_type;
```

**Cách đọc.** SUBSTR(credit_limit, 2) lấy từ ký tự thứ hai, sau ký hiệu tiền. ::numeric chuyển thành số trong kết quả. MIN và MAX trên TEXT sẽ so theo ký tự.

**Kết quả đối chiếu.** Cả ba nhóm đều có giá trị 0. Credit có 26 thẻ hạn mức 0, Debit có 3 và Debit (Prepaid) có 2. Mức lớn nhất lần lượt là 98.100, 151.223 và 145.

**Quyết định đề xuất.** Giữ mọi giá trị. Hỏi ý nghĩa hạn mức trên Debit và Prepaid. Không cộng hai loại đó vào hạn mức Credit và không xóa thẻ có hạn mức cao.

## C08 · Từ 26 thẻ hạn mức 0 đến số khách bị ảnh hưởng

**Vì sao kiểm tra?** Q8 cần tỷ số theo khách hàng. Một khách có thể có một thẻ hạn mức 0 và một thẻ khác hạn mức dương.

```sql
WITH per_customer AS (
    SELECT client_id,
           MIN(SUBSTR(credit_limit, 2)::numeric) AS smallest_limit,
           SUM(SUBSTR(credit_limit, 2)::numeric) AS total_limit
    FROM public.cards_data
    WHERE card_type = 'Credit'
    GROUP BY client_id
)
SELECT COUNT(*) AS credit_owners,
       COUNT(*) FILTER (WHERE smallest_limit = 0) AS any_zero,
       COUNT(*) FILTER (WHERE total_limit = 0) AS total_zero
FROM per_customer;
```

**Cách đọc.** Khối WITH gom Credit về một dòng mỗi khách. Vì C06 đã xác nhận các hạn mức trong tệp là số nguyên không âm, MIN = 0 nghĩa là có ít nhất một thẻ hạn mức 0, còn SUM = 0 nghĩa là toàn bộ hạn mức ghi nhận của khách bằng 0.

**Kết quả đối chiếu.** 1.313 chủ thẻ Credit. 25 người có ít nhất một hạn mức 0, trong đó 12 người có tổng bằng 0. Còn 13 người có cả hạn mức 0 và hạn mức dương.

| Cấp tính | Mốc đối chiếu |
|---|---:|
| Thẻ Credit có hạn mức 0 | 26 |
| Chủ thẻ Credit có ít nhất một hạn mức 0 | 25 |
| Chủ thẻ có tổng hạn mức Credit bằng 0 | 12 |
| Chủ thẻ có cả hạn mức 0 và hạn mức dương | 13 |

**Ứng dụng cho Q8.** Tính tổng chi Credit 30 ngày theo khách trong một truy vấn, tổng hạn mức Credit theo khách trong một truy vấn khác rồi mới ghép. Nếu ghép thẻ với từng lượt giao dịch trước khi cộng hạn mức, một thẻ chi 20 lần có thể làm mẫu số bị cộng 20 lần.

**Quyết định đề xuất.** Với 12 khách có tổng bằng 0, trả về NULL bằng cách chia cho NULLIF(total_limit, 0). Cần xác minh hạn mức được cấp riêng hay dùng chung và thời điểm hiệu lực. Đây là tổng ghi nhận trước khi kiểm các điều kiện đó.

## C09 · Đọc thời gian mở tài khoản và hạn thẻ

**Vì sao kiểm tra?** Kiểm mốc thời gian trước khi áp dụng tiêu chí thẻ mở trên hai năm ở Q9.

```sql
SELECT MIN(TO_DATE(acct_open_date, 'Mon-YY')) AS first_open,
       MAX(TO_DATE(acct_open_date, 'Mon-YY')) AS last_open,
       MIN(TO_DATE(expires, 'Mon-YY')) AS first_expiry,
       MAX(TO_DATE(expires, 'Mon-YY')) AS last_expiry
FROM public.cards_data;
```

**Cách đọc.** TO_DATE đọc tên tháng và năm hai chữ số. PostgreSQL trả ngày 01 theo quy ước. Chỉ dùng tháng và năm. Kiểm tra thế kỷ qua kết quả nhỏ nhất và lớn nhất trước khi dùng các câu sau.

**Kết quả đối chiếu.** Tháng mở từ 01/1991 tới 02/2020, tháng hết hạn từ 07/1997 tới 12/2024.

**Quyết định đề xuất.** Tại 31/10/2024, cả 6.146 mã thẻ đều ghi tháng mở tài khoản cách đó hơn 2 năm. Chưa biết số tài khoản riêng biệt. Tài khoản mở trước khi log bắt đầu vào 01/2022, nên log không đủ chứng minh thẻ chưa từng được dùng.

## C10 · So tháng mở với tháng hết hạn

**Vì sao kiểm tra?** Phân biệt một cặp ngày mâu thuẫn về thứ tự với thẻ có hạn ghi nhận trước tháng báo cáo.

```sql
WITH dates AS (
    SELECT TO_DATE(acct_open_date, 'Mon-YY') AS opened,
           TO_DATE(expires, 'Mon-YY') AS expiry
    FROM public.cards_data
)
SELECT COUNT(*) FILTER (WHERE expiry < opened) AS before_open,
       COUNT(*) FILTER (WHERE expiry = opened) AS same_month,
       COUNT(*) FILTER (WHERE expiry < DATE '2024-10-01') AS before_oct24,
       COUNT(*) FILTER (WHERE expiry = DATE '2024-10-01') AS in_oct24,
       COUNT(*) FILTER (WHERE expiry > DATE '2024-10-01') AS after_oct24
FROM dates;
```

**Cách đọc.** WITH chuyển hai cột sang ngày đại diện cho tháng. Hai cột đầu so với tháng mở. Ba cột cuối chia toàn bộ thẻ theo tháng 10/2024, không cộng chung cả năm cột.

**Kết quả đối chiếu.** 0 thẻ hết hạn trước tháng mở, 248 thẻ mở và hết hạn cùng tháng. Có 5.902 thẻ ghi hạn trước tháng 10/2024, 93 trong tháng và 151 sau tháng. Ba nhóm cuối cộng bằng 6.146.

**Cách tự phát hiện lỗi logic.** Dùng `expiry < opened` để tìm hạn trước tháng mở. Dùng `expiry = opened` để rà soát trường hợp cùng tháng. Hai điều kiện này không thể gộp thành một quy tắc xóa. Các tháng được ghi trên hai trường cũng có thể mô tả hai đối tượng khác nhau, tài khoản và phiên bản thẻ.

**Quyết định đề xuất.** Giữ nguyên và điều tra 248 trường hợp cùng tháng. Không mặc định ngày hết hạn là ngày đầu tháng. Chưa dùng con số 151 làm số thẻ đang hoạt động. C14 kiểm tra chéo với log.

## C11 · Kiểm tra năm đổi PIN

**Vì sao kiểm tra?** Trước khi phân tích lỗi Bad PIN theo thời gian đổi PIN, cần biết trường này có được cập nhật trong giai đoạn giao dịch không.

```sql
SELECT MIN(year_pin_last_changed) AS first_pin_year,
       MAX(year_pin_last_changed) AS last_pin_year,
       COUNT(*) FILTER (WHERE year_pin_last_changed <
           EXTRACT(YEAR FROM TO_DATE(acct_open_date, 'Mon-YY'))) AS before_open,
       COUNT(*) FILTER (WHERE year_pin_last_changed >
           EXTRACT(YEAR FROM TO_DATE(expires, 'Mon-YY'))) AS after_expiry
FROM public.cards_data;
```

**Cách đọc.** EXTRACT lấy năm để hai vế có cùng độ chi tiết. Chỉ xét năm nhỏ hơn hoặc lớn hơn. Nếu cùng năm thì chưa biết sự kiện nào diễn ra trước.

**Kết quả đối chiếu.** Năm đổi PIN từ 2002 đến 2020. Không có năm đổi trước năm mở. Có 268 mã thẻ có năm đổi PIN sau năm hết hạn ghi nhận.

**Quyết định đề xuất.** Giữ trường gốc và đối chiếu lịch sử cấp lại. Không giả định khách không đổi PIN từ 2021 hoặc lấy khoảng cách từ năm 2024 để kết luận nguyên nhân lỗi.

## C12 · Kiểm tra số thẻ của từng khách từ bước 4.1

**Vì sao kiểm tra?** Xác nhận quy ước đã chốt ở 4.1 rằng num_credit_cards đại diện cho tổng số thẻ mọi loại. So tổng toàn ngân hàng chưa đủ vì sai lệch có thể bù trừ.

```sql
WITH owned AS (
    SELECT client_id, COUNT(*) AS total_cards
    FROM public.cards_data
    GROUP BY client_id
)
SELECT COUNT(*) AS customers,
       COUNT(*) FILTER (WHERE o.total_cards IS NULL) AS no_card_record,
       COUNT(*) FILTER (WHERE u.num_credit_cards IS DISTINCT FROM
                        COALESCE(o.total_cards, 0)) AS mismatches
FROM public.users_data u
LEFT JOIN owned o ON o.client_id = u.id;
```

**Cách đọc.** Gom thẻ theo client_id trước khi ghép. LEFT JOIN giữ khách không có bản ghi thẻ. COALESCE dùng 0 khi không có dòng đếm. IS DISTINCT FROM nhận diện chênh lệch kể cả trường hợp giá trị khai báo bị NULL.

**Kết quả đối chiếu.** 2.000 khách, 0 khách thiếu bản ghi thẻ, 0 khách lệch số lượng.

**Quyết định đề xuất.** Tiếp tục dùng tổng thẻ mọi loại như đã thống nhất. Dùng C03 hoặc C08 khi cần riêng Credit.

## C13 · Phân biệt thẻ thiếu log với chủ thẻ thiếu log

**Vì sao kiểm tra?** Q9 dễ nhầm thiếu lịch sử với việc khách mở thẻ rồi bỏ. Cần biết khách có xuất hiện với một thẻ khác hay không.

```sql
WITH seen AS (
    SELECT DISTINCT card_id, client_id
    FROM public.transactions_data
), owners AS (
    SELECT DISTINCT client_id FROM seen
)
SELECT COUNT(*) FILTER (WHERE s.card_id IS NOT NULL) AS with_log,
       COUNT(*) FILTER (WHERE o.client_id IS NULL) AS owner_unseen,
       COUNT(*) FILTER (WHERE s.card_id IS NULL
                        AND o.client_id IS NOT NULL) AS other_card_only,
       COUNT(*) FILTER (WHERE s.card_id IS NULL AND o.client_id IS NOT NULL
            AND TO_DATE(c.expires, 'Mon-YY') < DATE '2024-10-01') AS expired_in_other
FROM public.cards_data c
LEFT JOIN seen s ON s.card_id = c.id AND s.client_id = c.client_id
LEFT JOIN owners o ON o.client_id = c.client_id;
```

**Cách đọc.** Khối seen giữ một cặp thẻ–khách cho mọi lượt kể cả lỗi và hoàn. owners giữ một dòng cho mỗi người có log. Hai LEFT JOIN giữ đủ danh mục. Cột cuối là tập con của cột thứ ba.

**Kết quả đối chiếu.** 896 thẻ có log. 5.006 thẻ thuộc khách không có log. 244 thẻ không thấy log nhưng chủ có giao dịch bằng thẻ khác, trong đó 239 thẻ ghi hạn trước 10/2024. Kiểm tổng 896 + 5.006 + 244 = 6.146.

| Chủ có log? | Mã thẻ có log? | Số thẻ | Ý nghĩa |
|---|---|---:|---|
| Có | Có | 896 | Có ít nhất một lượt bất kỳ |
| Không | Không | 5.006 | Cần xác minh phạm vi trích xuất |
| Có | Không | 244 | Có thể xem thêm thẻ thay thế và hạn thẻ |

**Vì sao phải dùng LEFT JOIN?** Nếu bắt đầu từ transactions_data hoặc chỉ giữ dòng có khớp, cả 5.250 mã thẻ cần tìm sẽ biến mất. Tách hai danh sách đã loại lặp giúp tránh ghép mọi thẻ của một người với mọi giao dịch của người đó.

**Quyết định đề xuất.** Năm thẻ còn lại cần kiểm tra hiệu lực và phạm vi log. Không gọi 5.250 thẻ thiếu log là thẻ ngủ đông. Không đóng thẻ từ kết quả này.

## C14 · Đối chiếu tháng giao dịch, khả năng dùng chip và hạn mức

**Vì sao kiểm tra?** Đây là phép thử quan trọng nhất trước khi áp dụng điều kiện hiệu lực của thẻ. Nếu loại mọi giao dịch sau hạn thì báo cáo chi tiêu có thể thay đổi mạnh.

```sql
WITH checks AS (
    SELECT c.id, t.use_chip, c.has_chip, c.card_type,
           SUBSTR(c.credit_limit, 2)::numeric AS lim,
           DATE_TRUNC('month', TO_DATE(SPLIT_PART(t."date", ' ', 1), 'MM/DD/YY'))::date AS tx_month,
           TO_DATE(c.acct_open_date, 'Mon-YY') AS opened,
           TO_DATE(c.expires, 'Mon-YY') AS expiry
    FROM public.transactions_data t
    JOIN public.cards_data c ON c.id = t.card_id AND c.client_id = t.client_id
)
SELECT COUNT(*) AS attempts,
       COUNT(*) FILTER (WHERE tx_month < opened) AS before_open,
       COUNT(*) FILTER (WHERE tx_month > expiry) AS after_expiry,
       COUNT(DISTINCT id) FILTER (WHERE tx_month > expiry) AS cards_after_expiry,
       COUNT(*) FILTER (WHERE NOT has_chip AND use_chip = 'Chip Transaction') AS chip_conflict,
       COUNT(*) FILTER (WHERE card_type = 'Credit' AND lim = 0) AS zero_limit_attempts,
       COUNT(DISTINCT id) FILTER (WHERE card_type = 'Credit' AND lim = 0) AS zero_limit_cards
FROM checks;
```

**Cách đọc.** Dùng định dạng tháng/ngày/năm đã kiểm ở bước nhập. SPLIT_PART lấy phần ngày trước dấu cách, DATE_TRUNC đưa thời điểm giao dịch về tháng để so với opened và expiry. Cột id lấy từ bảng thẻ. COUNT(*) đếm lượt, COUNT(DISTINCT id) đếm thẻ. Các cờ có thể chồng lấn.

**Kết quả đối chiếu.** 157.224 lượt sau ghép. Không có lượt trước tháng mở. Có 106.870 lượt trên 854 thẻ sau tháng hết hạn. Không có Chip Transaction trên thẻ ghi không có chip. Có 432 lượt trên 3 thẻ Credit với hạn mức ghi nhận bằng 0.

**Đọc từ trái sang phải.** Trước hết kiểm `attempts = 157224`. Sau đó xem `after_expiry / attempts` ≈ 67,97% theo lượt. Cuối cùng xem có bao nhiêu mã thẻ phát sinh các lượt đó. Mẫu số của tỷ lệ theo thẻ là 896 thẻ có log khi cùng kỳ. Đừng dùng 6.146 để trả lời tỷ lệ trong tập có log.

**Điều cần xác minh.** Tệp thẻ và log có cùng thời điểm chốt không? Cấp lại thẻ có dùng lại mã không? Có bảng lịch sử ngày hết hạn và hạn mức không? Trước khi có câu trả lời, không tự cộng thêm năm vào hạn thẻ. Giữ điều kiện kiểm tra ở dạng cờ.

**Quyết định đề xuất.** Giữ các lượt và ghi nhận mâu thuẫn cần xác minh. 432 là số lượt gồm cả lỗi và hoàn, chưa phải số lần vượt hạn mức. Yêu cầu lịch sử gia hạn và thay đổi hạn mức. Không cộng hạn mức từ bảng đã ghép này.

## C15 · Kiểm tra lại 4 khách điểm tốt chưa thấy chi Credit

**Vì sao kiểm tra?** Kiểm tra giả thuyết Marketing về nhóm điểm tốt sở hữu Credit nhưng chưa thấy chi qua Credit. Ngưỡng 740 là tiêu chí thử từ bước 4.1.

```sql
WITH activity AS (
    SELECT t.client_id,
           COUNT(*) FILTER (WHERE c.card_type = 'Credit'
                             AND t.amount > 0
                             AND NULLIF(TRIM(t.errors), '') IS NULL) AS credit_spends
    FROM public.transactions_data t
    JOIN public.cards_data c ON c.id = t.card_id
    GROUP BY t.client_id
)
SELECT COUNT(DISTINCT u.id) AS customers,
       COUNT(*) AS credit_cards,
       COUNT(*) FILTER (WHERE TO_DATE(c.expires, 'Mon-YY')
                         < DATE '2024-10-01') AS expiry_before_oct24
FROM public.users_data u
JOIN activity a ON a.client_id = u.id
JOIN public.cards_data c ON c.client_id = u.id
WHERE u.credit_score >= 740
  AND c.card_type = 'Credit'
  AND a.credit_spends = 0;
```

**Cách đọc.** Khối activity chỉ có khách có ít nhất một lượt bất kỳ. FILTER đếm khoản Credit dương không ghi lỗi. Đưa bộ lọc vào WHERE ngay trong khối này sẽ làm mất nhóm có 0 lượt chi. Sau khi gom về khách, ghép lại thẻ Credit để kiểm hạn từng thẻ.

**Kết quả đối chiếu.** 4 khách có 6 thẻ Credit. Cả 6 có tháng hết hạn ghi nhận trước 10/2024.

**Diễn giải theo 4.1.** Trong 640 người có điểm từ 740, 454 người sở hữu Credit. Trong 454 người này, 71 người có log bất kỳ. Có 67 người có chi Credit theo quy ước và 4 người còn lại được kiểm ở C15. 383 người vắng log không nằm trong phép kiểm này.

**Quyết định đề xuất.** Đưa 4 hồ sơ vào nhóm cần kiểm tra hiệu lực và lịch sử. Chưa đủ bằng chứng về sở thích dùng thẻ hay nhu cầu tăng hạn mức. Khi cần tìm người ít dùng, còn phải xem tần suất của 67 khách đã có chi Credit.

## Nhật ký vấn đề cần mang sang các bước sau

| Ưu tiên | Bằng chứng | Xử lý dự kiến | Điều kiện để kết luận |
|---|---|---|---|
| Cao · C09–C11, C14 | 106.870 lượt sau tháng hết hạn, 268 thẻ có năm đổi PIN sau năm hết hạn | Giữ dữ liệu, chuẩn hóa tháng và gắn cờ riêng. Kiểm tra phiên bản thẻ | Cần lịch sử phát hành, gia hạn và thời điểm trích xuất trước khi xác định đang hiệu lực |
| Cao · C07–C08, C14 | 26 thẻ Credit hạn mức 0. Có 432 lượt trên 3 thẻ trong nhóm | Chuyển hạn mức sang NUMERIC sau kiểm tra. Giữ số 0. Để tỷ số trống khi mẫu số bằng 0 | Xác nhận hạn mức dùng chung hay riêng, đơn vị và hiệu lực. Trình bày Q8 là chi 30 ngày / hạn mức ghi nhận |
| Cao · C13, C15 | 5.250 thẻ không có log. Có 4 người điểm tốt với 6 thẻ Credit cần xác minh | Phân biệt thiếu dữ liệu ở khách với thiếu ở thẻ. Kiểm tra lại theo từng tháng ở 4.3 | Chưa kết luận thẻ ngủ đông, khách rời bỏ hoặc cần nâng hạn mức |
| Trung bình · C10–C11 | 248 trường hợp mở và hết hạn cùng tháng. Năm đổi PIN muộn nhất là 2020 | Không tự sửa ngày, không gán ngày đổi PIN chính xác từ năm | Chờ định nghĩa vòng đời thẻ. Dùng log ở 4.3 để xác định lỗi PIN lặp và lần giao dịch kế tiếp |
| Giữ nguyên · C01–C05, C12 | 6.146 thẻ, 2.000 khách. Số thẻ theo chủ khớp ở tất cả hồ sơ | Giữ ba loại thẻ và bốn thương hiệu, phân biệt số thẻ với số phát hành | Đối soát tổng số thẻ theo loại và thương hiệu. Không cộng số chủ giữa các nhóm |

## Quyết định đã thống nhất ở bước 4.2

Giữ đủ 6.146 mã thẻ. Chuẩn hóa kiểu ở bước làm sạch, giữ nguyên giá trị nguồn. Đã thống nhất hướng xử lý trong nhật ký trên và các quy tắc dưới đây. Những điểm cần chủ nguồn xác minh vẫn được giữ riêng.

1. **Sở hữu và sử dụng.** Đếm thẻ theo id, chủ thẻ theo client_id. Phân biệt thẻ thuộc danh mục, thẻ có ít nhất một log và thẻ có chi dương không ghi lỗi trong từng kỳ. Tỷ lệ 896/6.146 = 14,58% chỉ đo mức bao phủ của log toàn kỳ. Chưa có mẫu số thẻ còn hiệu lực để tính tỷ lệ hoạt động.
2. **Hạn mức và Q8.** Chỉ lấy Credit. Tính chi trên toàn bộ thẻ Credit của khách trong kỳ, kể cả thẻ ghi hạn mức 0. Tính tổng hạn mức ghi nhận riêng, mỗi mã thẻ một lần. Mẫu bằng 0 hoặc chưa xác định thì trả NULL. Với khách có cả thẻ hạn mức 0 và thẻ hạn mức dương, báo riêng mức ảnh hưởng của chi trên thẻ hạn mức 0. Chưa biết các thẻ có dùng chung hạn mức hay không.
3. **Vòng đời.** Chuyển tháng mở và hết hạn sang mốc tháng. Gắn cờ bất nhất ở bước kiểm tra, giữ các lượt sau tháng hết hạn trong tổng quan sát và so thêm kết quả khi tách chúng. Không suy ra trạng thái hoạt động hoặc nguyên nhân lỗi PIN từ năm đổi PIN.

### Kiểm tra chuyển tiếp trên CSV gốc

| Phạm vi | Mốc cần tái lập khi truy vấn SQL | Việc cần quyết định sau kiểm tra |
|---|---|---|
| 4.3 · Ba thẻ Credit có hạn mức 0 và có log | 432 lượt = 354 dương không ghi lỗi + 68 âm không ghi lỗi + 10 có lỗi. Trong 10 lượt lỗi có 8 dương và 2 âm | Tách trạng thái lỗi trước khi phân tích dấu tiền để không đếm trùng. Không coi 432 lượt là chi tiêu vượt hạn mức |
| 4.3 · Q8, 02–31/10/2024 | Trên ba thẻ nói trên có 14 lượt dương không ghi lỗi trong kỳ. Có 8 lượt thuộc chủ thẻ có tổng hạn mức Credit bằng 0, 6 lượt thuộc chủ thẻ có tổng dương | Kiểm riêng phần chi có mẫu bằng 0, giữ trong tổng chi. Không thay tỷ số chưa xác định bằng 0% |
| 4.4 · MCC | 109 mã, 108 mô tả. Mã 3722 và 4112 cùng ghi Passenger Railways, lần lượt có 214 và 27 lượt | Giữ riêng theo mã, kiểm lại mô tả với chủ nguồn. Đối chiếu cả hai mã trước khi lập Top MCC và P95 |
| 4.5 · Đối soát liên bảng | Ghép dữ liệu ở cấp giao dịch phải giữ 157.224 ID và tổng tiền có dấu 6.874.483,49 gồm cả lỗi. Kiểm thêm theo tháng, loại thẻ và MCC | Kiểm khóa, đúng chủ thẻ, các lượt bị mất hoặc nhân bản. Không cộng tiền từ bảng đã tách nhiều mã lỗi |

**Tự kiểm tra.** Bạn đã hiểu bước 4.2 nếu giải thích được vì sao 26 thẻ không đồng nghĩa với 26 khách, vì sao tổng 9.238 không thay thế 6.146, vì sao 5.250 thẻ vắng log chưa đủ để đóng thẻ và vì sao cần giữ các giao dịch sau tháng hết hạn để kiểm tra tiếp.

Xem lại [kết quả 4.1](04_1_users_data_profiling.md) và [phân tích ảnh hưởng đến tổng chi](02_data_understanding.md). Chưa thực hiện UPDATE, DELETE hoặc ALTER trên bất kỳ bảng nào.
