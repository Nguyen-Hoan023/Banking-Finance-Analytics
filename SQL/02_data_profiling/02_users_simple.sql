-- 4.1 | Bản thực hành ngắn cho aurora_bank. Chọn từng câu rồi nhấn F5.
-- 01–08 chỉ đọc users_data. 09–10 kiểm tra thêm ý nghĩa nghiệp vụ.
-- Các số bên dưới là mốc đối chiếu cho bản CSV hiện tại.

-- 01. Có đủ khách hàng không? ID là khóa chính nên đã chặn trùng và NULL.
SELECT COUNT(*) AS customers, MIN(id) AS first_id, MAX(id) AS last_id
FROM public.users_data;
-- 2.000 khách, ID 0–1.999. Giữ ID 0.

-- 02. Bao nhiêu hồ sơ thiếu ít nhất một trường?
-- IS NOT NULL trên cả dòng của PostgreSQL chỉ đúng khi mọi cột đều khác NULL.
SELECT COUNT(*) AS incomplete_rows
FROM public.users_data AS u
WHERE NOT (u IS NOT NULL);
-- 0. Chuỗi trắng và giá trị sai định dạng vẫn có thể lọt qua. Xem U02 bản đầy đủ.

-- 03. Nhãn giới tính có bị tách thành nhiều cách viết không?
SELECT gender, COUNT(*) AS customers
FROM public.users_data
GROUP BY gender
ORDER BY customers DESC;
-- Female 1.016, Male 984. Tổng hai nhóm phải bằng 2.000.

-- 04. Tuổi, tháng sinh, điểm và số thẻ nằm trong khoảng nào?
SELECT MIN(current_age) AS min_age, MAX(current_age) AS max_age,
       MIN(retirement_age) AS min_retirement, MAX(retirement_age) AS max_retirement,
       MIN(birth_month) AS first_month, MAX(birth_month) AS last_month,
       MIN(credit_score) AS min_score, MAX(credit_score) AS max_score,
       MIN(num_credit_cards) AS min_cards, MAX(num_credit_cards) AS max_cards
FROM public.users_data;
-- 18–101, 50–79, 1–12, 480–850, 1–9. Tuổi 101 cần xác minh trước khi xử lý.

-- 05. Kiểm tra phân bố tuổi đúng như ghi nhận trong hồ sơ.
SELECT current_age, COUNT(*) AS customers
FROM public.users_data
GROUP BY current_age
ORDER BY current_age;
-- 80 giá trị tuổi, từ 18 đến 101. Giữ nguyên current_age.

-- 06. Ba cột tiền có đúng dạng $ theo sau bởi các chữ số như tệp này không?
-- !~ nghĩa là không khớp mẫu. Nếu kết quả khác 0, kiểm tra U07 trước khi chạy 07.
SELECT COUNT(*) AS rows_to_review
FROM public.users_data
WHERE yearly_income     !~ '^[$][0-9]+$'
   OR per_capita_income !~ '^[$][0-9]+$'
   OR total_debt        !~ '^[$][0-9]+$';
-- 0. Đây là kiểm tra định dạng của tệp hiện tại. Số âm hoặc số lẻ cần xem riêng.

-- 07. Sau khi 02 và 06 đều bằng 0, thử bỏ ký hiệu $ và đọc tiền dưới dạng số.
SELECT MIN(SUBSTR(yearly_income, 2)::numeric) AS min_income,
       MAX(SUBSTR(yearly_income, 2)::numeric) AS max_income,
       COUNT(*) FILTER (WHERE SUBSTR(per_capita_income, 2)::numeric = 0) AS zero_per_capita,
       COUNT(*) FILTER (WHERE SUBSTR(total_debt, 2)::numeric = 0) AS zero_debt
FROM public.users_data;
-- 1, 307.018, 15, 102. Giữ nguyên mọi giá trị kể cả 0 và ngoại lệ.

-- 08. Có bao nhiêu tọa độ không đúng dạng số thập phân thông thường?
SELECT COUNT(*) FILTER (WHERE latitude !~ '^[+-]?[0-9]+([.][0-9]+)?$') AS bad_latitude,
       COUNT(*) FILTER (WHERE longitude !~ '^[+-]?[0-9]+([.][0-9]+)?$') AS bad_longitude
FROM public.users_data;
-- 45 vĩ độ không hợp lệ. Chuyển từng tọa độ hợp lệ sang số, giữ nguyên hồ sơ.
-- Kiểm tra định dạng chưa kiểm tra miền số. Xem U13 để kiểm tra miền.

-- 09. num_credit_cards đếm mọi loại thẻ. Bao nhiêu chủ thẻ không có Credit?
SELECT COUNT(*) AS customers_without_credit
FROM public.users_data AS u
WHERE u.num_credit_cards > 0
  AND NOT EXISTS (
      SELECT 1 FROM public.cards_data AS c
      WHERE c.client_id = u.id AND c.card_type = 'Credit'
  );
-- 687. Dùng cards_data để xác định chủ thẻ Credit. Xem U15 để đối chiếu đầy đủ.

-- 10. Trong nhóm sinh từ năm 1997, có bao nhiêu khách xuất hiện trong log?
SELECT COUNT(*) AS profiles, COUNT(t.client_id) AS with_log
FROM public.users_data AS u
LEFT JOIN (SELECT DISTINCT client_id FROM public.transactions_data) AS t
       ON t.client_id = u.id
WHERE u.birth_year >= 1997;
-- 236 hồ sơ, 0 khách có log. Chưa đủ dữ liệu so sánh chi tiêu nhóm này.
