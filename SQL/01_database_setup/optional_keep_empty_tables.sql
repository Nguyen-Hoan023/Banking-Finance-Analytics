-- Chỉ dùng nếu đã tạo đủ 4 bảng theo bản rút gọn 11/2/10/12 và chưa nhập dữ liệu.
-- Chuyển bảng trống cũ sang schema riêng, không xóa. Sau đó chạy 01_create_tables.sql.
BEGIN;
DO $guard$
BEGIN
    IF current_database() <> 'aurora_bank' THEN
        RAISE EXCEPTION 'Wrong database. Select aurora_bank.';
    END IF;
    LOCK TABLE public.users_data, public.mcc_codes, public.cards_data,
               public.transactions_data IN ACCESS EXCLUSIVE MODE NOWAIT;
    IF EXISTS (SELECT FROM public.users_data) OR EXISTS (SELECT FROM public.cards_data)
       OR EXISTS (SELECT FROM public.mcc_codes) OR EXISTS (SELECT FROM public.transactions_data) THEN
        RAISE EXCEPTION 'Existing data detected. Tables left unchanged.';
    END IF;
    IF EXISTS (
        SELECT 1 FROM (VALUES
          ('users_data', 'id,current_age,retirement_age,birth_year,birth_month,gender,per_capita_income,yearly_income,total_debt,credit_score,num_credit_cards'),
          ('mcc_codes', 'mcc_id,description'),
          ('cards_data', 'id,client_id,card_brand,card_type,expires,has_chip,num_cards_issued,credit_limit,acct_open_date,year_pin_last_changed'),
          ('transactions_data', 'id,date,client_id,card_id,amount,use_chip,merchant_id,merchant_city,merchant_state,zip,mcc,errors')
        ) AS expected(tbl, cols)
        WHERE expected.cols IS DISTINCT FROM (
            SELECT string_agg(column_name, ',' ORDER BY ordinal_position)
            FROM information_schema.columns
            WHERE table_schema = 'public' AND table_name = expected.tbl
        )
    ) THEN
        RAISE EXCEPTION 'Expected the earlier reduced schema. Tables left unchanged.';
    END IF;
    CREATE SCHEMA previous_empty_setup;
    ALTER TABLE public.users_data SET SCHEMA previous_empty_setup;
    ALTER TABLE public.mcc_codes SET SCHEMA previous_empty_setup;
    ALTER TABLE public.cards_data SET SCHEMA previous_empty_setup;
    ALTER TABLE public.transactions_data SET SCHEMA previous_empty_setup;
END
$guard$;
COMMIT;
