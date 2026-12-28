-- 4.1 | Xem thử quy tắc đã thống nhất, chỉ đọc. Không ghi đè bảng gốc.
-- Chỉ dùng tại máy phân tích. Không đưa tọa độ nhà vào Power BI.
-- Ba cột tiền trong tệp đã qua kiểm tra định dạng ở 02_users_simple.sql, câu 06.
WITH parsed AS (
    SELECT id, current_age, credit_score, num_credit_cards,
           CASE WHEN trim(per_capita_income) ~ '^[$][+-]?[0-9]+([.][0-9]+)?$'
                THEN substr(trim(per_capita_income), 2)::numeric END AS per_capita_income,
           CASE WHEN trim(yearly_income) ~ '^[$][+-]?[0-9]+([.][0-9]+)?$'
                THEN substr(trim(yearly_income), 2)::numeric END AS yearly_income,
           CASE WHEN trim(total_debt) ~ '^[$][+-]?[0-9]+([.][0-9]+)?$'
                THEN substr(trim(total_debt), 2)::numeric END AS total_debt,
           CASE WHEN trim(latitude) ~ '^[+-]?[0-9]+([.][0-9]+)?$'
                THEN trim(latitude)::numeric END AS lat,
           CASE WHEN trim(longitude) ~ '^[+-]?[0-9]+([.][0-9]+)?$'
                THEN trim(longitude)::numeric END AS lon
    FROM public.users_data
)
SELECT id, current_age, per_capita_income, yearly_income, total_debt,
       CASE WHEN yearly_income > 0 THEN total_debt / yearly_income END
           AS debt_to_annual_income,
       credit_score,
       CASE
           WHEN credit_score BETWEEN 300 AND 579 THEN 'Poor'
           WHEN credit_score BETWEEN 580 AND 669 THEN 'Fair'
           WHEN credit_score BETWEEN 670 AND 739 THEN 'Good'
           WHEN credit_score BETWEEN 740 AND 799 THEN 'Very Good'
           WHEN credit_score BETWEEN 800 AND 850 THEN 'Excellent'
       END AS credit_score_bucket,
       num_credit_cards AS total_cards,
       CASE WHEN lat BETWEEN -90 AND 90 THEN lat END AS latitude,
       CASE WHEN lon BETWEEN -180 AND 180 THEN lon END AS longitude
FROM parsed;
