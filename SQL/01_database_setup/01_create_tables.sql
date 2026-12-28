-- pgAdmin 4 > aurora_bank > Query Tool. Chạy toàn bộ một lần.
-- Thứ tự cột khớp 4 CSV gốc trong Raw data. Không dùng các bản rút gọn ở Import.
BEGIN;
DO $guard$
BEGIN
    IF current_database() <> 'aurora_bank' THEN
        RAISE EXCEPTION 'Open Query Tool on aurora_bank, current database is %', current_database();
    END IF;
END
$guard$;

CREATE TABLE public.users_data (
    id                  integer PRIMARY KEY,
    current_age         smallint,
    retirement_age      smallint,
    birth_year          smallint,
    birth_month         smallint,
    gender              text,
    address             text,
    latitude            text,
    longitude           text,
    per_capita_income   text,
    yearly_income       text,
    total_debt          text,
    credit_score        smallint,
    num_credit_cards    smallint
);

CREATE TABLE public.mcc_codes (
    mcc_id              text PRIMARY KEY,
    description         text
);

CREATE TABLE public.cards_data (
    id                    integer PRIMARY KEY,
    client_id             integer NOT NULL REFERENCES public.users_data (id),
    card_brand            text,
    card_type             text,
    card_number           text,
    expires               text,
    cvv                   text,
    has_chip              boolean,
    num_cards_issued      smallint,
    credit_limit          text,
    acct_open_date        text,
    year_pin_last_changed smallint,
    CONSTRAINT uq_card_owner UNIQUE (id, client_id)
);

CREATE TABLE public.transactions_data (
    id                  bigint PRIMARY KEY,
    "date"              text,
    client_id           integer NOT NULL REFERENCES public.users_data (id),
    card_id             integer NOT NULL,
    amount              numeric(18,2),
    use_chip            text,
    merchant_id         integer,
    merchant_city       text,
    merchant_state      text,
    zip                 text,
    mcc                 text NOT NULL REFERENCES public.mcc_codes (mcc_id),
    errors              text,
    CONSTRAINT fk_tx_card_owner FOREIGN KEY (card_id, client_id)
        REFERENCES public.cards_data (id, client_id)
);

COMMENT ON COLUMN public.transactions_data."date" IS 'Source M/D/YY HH:MI. Parse as MDY for analysis.';
COMMENT ON COLUMN public.transactions_data.use_chip IS 'Channel: Chip, Swipe, Online.';
COMMENT ON COLUMN public.cards_data.expires IS 'Source Mon-YY, month precision only.';
COMMENT ON COLUMN public.cards_data.credit_limit IS 'Source includes dollar sign. Convert after validation.';
COMMENT ON COLUMN public.users_data.latitude IS 'Preserve source text. Check non-numeric values before conversion.';
COMMIT;
