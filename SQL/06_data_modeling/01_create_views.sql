-- 08.2A–E | Cài lần đầu. Chạy toàn file bằng F5 trong tab mới sau 00.
-- Tạo đủ 5 view hoặc không tạo view nào. Không ghi đè đối tượng cùng tên.
-- Nếu 4 view A–D đã đúng và chỉ thiếu lịch, chạy riêng CREATE VIEW của khối E.
-- Nếu có lỗi và tab vẫn ở trạng thái lỗi, chạy riêng ROLLBACK trong tab đó.
BEGIN;
SET LOCAL lock_timeout = '5s';

DO $guard$
BEGIN
    IF current_database() <> 'aurora_bank' THEN
        RAISE EXCEPTION 'Expected aurora_bank, connected to %', current_database();
    END IF;
END
$guard$;

-- A. Một dòng mỗi khách. Giữ cả khách không có lịch sử giao dịch.
CREATE VIEW public.dim_customer AS
SELECT
    id AS client_id,
    current_age,
    birth_year,
    gender,
    yearly_income,
    total_debt,
    credit_score,
    credit_score_bucket,
    debt_to_annual_income
FROM public.users_data;

-- B. Một dòng mỗi thẻ. client_id giúp tính hạn mức theo nhóm khách.
-- Không đưa card_number hoặc cvv vào model.
CREATE VIEW public.dim_card AS
SELECT
    id AS card_id,
    client_id,
    card_type,
    card_brand,
    has_chip,
    credit_limit,
    acct_open_date,
    expires,
    year_pin_last_changed
FROM public.cards_data;

-- C. Một dòng mỗi mã. Dùng nhãn có mã để tách hai MCC trùng tên.
CREATE VIEW public.dim_mcc AS
SELECT
    mcc_id,
    mcc_label,
    is_money_transfer
FROM public.mcc_codes;

-- D. Một dòng mỗi lượt thử. Không lọc lỗi, tiền âm, tiền 0 hoặc sau hạn.
-- Không JOIN bảng thẻ vào đây vì hạn mức sẽ lặp theo số lượt.
CREATE VIEW public.fact_transaction AS
SELECT
    id AS transaction_id,
    client_id,
    card_id,
    mcc,
    transaction_datetime,
    transaction_datetime::date AS transaction_date,
    amount,
    transaction_type,
    transaction_method,
    merchant_id,
    merchant_city,
    merchant_state,
    errors,
    is_error,
    is_bad_pin,
    is_after_expiry,
    is_location_inconsistent
FROM public.transactions_data;

-- E. Một dòng mỗi ngày, từ đầu năm đầu tiên đến hết năm cuối có log.
-- Dùng timestamp không múi giờ, cùng kiểu với transaction_datetime.
CREATE VIEW public.dim_date AS
WITH bounds AS (
    SELECT
        DATE_TRUNC('year', MIN(transaction_datetime)) AS first_day,
        DATE_TRUNC('year', MAX(transaction_datetime))
            + INTERVAL '1 year' - INTERVAL '1 day' AS last_day
    FROM public.transactions_data
),
calendar AS (
    SELECT GENERATE_SERIES(first_day, last_day, INTERVAL '1 day')::date AS date
    FROM bounds
)
SELECT
    date,
    EXTRACT(YEAR FROM date)::int AS year,
    'Q' || EXTRACT(QUARTER FROM date)::int AS quarter,
    EXTRACT(MONTH FROM date)::int AS month_number,
    'Tháng ' || EXTRACT(MONTH FROM date)::int AS month_name,
    TO_CHAR(date, 'YYYY-MM') AS year_month
FROM calendar;

COMMIT;
