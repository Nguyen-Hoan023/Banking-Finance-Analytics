-- Aurora Bank | 05.4 Final Data Validation | PostgreSQL 18
-- Mở tab mới tại aurora_bank sau khi COMMIT. F5 toàn bộ file, không chọn riêng từng dòng.
-- Một SELECT chỉ đọc. Mốc cố định cho CSV 01/2022–10/2024 sau bước 5.3.
-- CHECK xếp đầu. NULL ở actual cũng là CHECK. Không sửa dữ liệu để ép khớp mốc.
-- Mỗi khối WITH trả về một dòng tổng hợp. Danh sách VALUES ở cuối đặt tên và mốc so sánh.

WITH u AS (
    SELECT COUNT(*) AS dong, COUNT(DISTINCT id) AS ma,
           COUNT(*) - COUNT(latitude) AS thieu_lat,
           COUNT(*) - COUNT(longitude) AS thieu_lon,
           COUNT(*) FILTER (WHERE abs(latitude)>90 OR abs(longitude)>180) AS sai_mien,
           SUM(per_capita_income) AS thu_nhap_dau_nguoi,
           SUM(yearly_income) AS thu_nhap, SUM(total_debt) AS no,
           COUNT(*) FILTER (WHERE per_capita_income IS NULL OR yearly_income IS NULL
               OR total_debt IS NULL OR yearly_income <= 0
               OR debt_to_annual_income IS DISTINCT FROM total_debt / NULLIF(yearly_income,0)) AS sai_ty_so,
           COUNT(*) FILTER (WHERE credit_score_bucket IS NULL OR credit_score_bucket IS DISTINCT FROM
               CASE WHEN credit_score BETWEEN 300 AND 579 THEN 'Poor'
                    WHEN credit_score BETWEEN 580 AND 669 THEN 'Fair'
                    WHEN credit_score BETWEEN 670 AND 739 THEN 'Good'
                    WHEN credit_score BETWEEN 740 AND 799 THEN 'Very Good'
                    WHEN credit_score BETWEEN 800 AND 850 THEN 'Excellent' END) AS sai_nhom
    FROM public.users_data
),
c AS (
    SELECT COUNT(*) AS dong, COUNT(DISTINCT id) AS ma, COUNT(DISTINCT client_id) AS chu,
           SUM(credit_limit) AS tong, SUM(num_cards_issued) AS phat_hanh,
           COUNT(*) FILTER (WHERE credit_limit IS NULL OR credit_limit<0
               OR acct_open_date IS NULL OR expires IS NULL OR expires<acct_open_date
               OR EXTRACT(day FROM expires)<>1 OR EXTRACT(day FROM acct_open_date)<>1) AS sai,
           COUNT(*) FILTER (WHERE is_zero_credit_limit) AS bang_0,
           COUNT(*) FILTER (WHERE same_open_expiry_month) AS cung_thang,
           COUNT(*) FILTER (WHERE pin_year_after_expiry) AS pin_cu,
           COUNT(*) FILTER (WHERE is_zero_credit_limit IS DISTINCT FROM (credit_limit=0)
               OR same_open_expiry_month IS DISTINCT FROM (acct_open_date=expires)
               OR pin_year_after_expiry IS DISTINCT FROM (year_pin_last_changed>EXTRACT(year FROM expires))) AS lech_co
    FROM public.cards_data
),
m AS (
    SELECT COUNT(*) AS dong, COUNT(DISTINCT mcc_id) AS ma,
           COUNT(DISTINCT description) AS ten, COUNT(DISTINCT mcc_label) AS nhan,
           COUNT(*) FILTER (WHERE is_money_transfer) AS chuyen,
           COUNT(*) FILTER (WHERE mcc_id !~ '^[0-9]{4}$' OR NULLIF(TRIM(description),'') IS NULL
               OR mcc_label IS DISTINCT FROM (mcc_id || ' - ' || TRIM(description))
               OR is_money_transfer IS DISTINCT FROM (mcc_id='4829')) AS sai
    FROM public.mcc_codes
),
t AS (
    SELECT COUNT(*) AS dong, COUNT(DISTINCT id) AS ma,
           COUNT(DISTINCT client_id) AS khach, COUNT(DISTINCT card_id) AS the, COUNT(DISTINCT mcc) AS mcc,
           COUNT(*) FILTER (WHERE transaction_datetime IS NULL OR amount IS NULL
               OR transaction_method IS NULL OR transaction_method NOT IN
                  ('Online Transaction','Swipe Transaction','Chip Transaction')) AS sai,
           COUNT(DISTINCT DATE_TRUNC('month',transaction_datetime)) AS thang,
           COUNT(*) FILTER (WHERE transaction_datetime < DATE '2022-01-01'
                              OR transaction_datetime >= DATE '2024-11-01') AS ngoai_ky,
           COUNT(*) - COUNT(merchant_state) AS thieu_bang, COUNT(*) - COUNT(zip) AS thieu_zip,
           COUNT(*) FILTER (WHERE is_error) AS loi, COUNT(*) FILTER (WHERE is_bad_pin) AS pin,
           COUNT(*) FILTER (WHERE is_multiple_errors) AS da_loi,
           COUNT(*) FILTER (WHERE is_location_inconsistent) AS dia_diem,
           COUNT(*) FILTER (WHERE is_after_expiry) AS sau_han,
           COUNT(*) FILTER (WHERE amount<0) AS am, COUNT(*) FILTER (WHERE amount=0) AS bang_0,
           COUNT(*) FILTER (WHERE is_error IS DISTINCT FROM (NULLIF(TRIM(errors),'') IS NOT NULL)
               OR is_bad_pin IS DISTINCT FROM COALESCE(errors LIKE '%Bad PIN%',FALSE)
               OR is_multiple_errors IS DISTINCT FROM COALESCE(errors LIKE '%,%',FALSE)
               OR is_location_inconsistent IS DISTINCT FROM COALESCE(
                   merchant_city='ONLINE' AND transaction_method<>'Online Transaction',FALSE)
               OR transaction_type IS DISTINCT FROM
                   CASE WHEN amount>0 THEN 'Spend' WHEN amount<0 THEN 'Refund' ELSE 'Zero' END) AS lech_co,
           SUM(amount) AS tong,
           SUM(amount) FILTER (WHERE NOT is_error AND transaction_type='Spend') AS chi,
           SUM(amount) FILTER (WHERE NOT is_error AND transaction_type='Refund') AS hoan,
           SUM(amount) FILTER (WHERE NOT is_error) AS rong
    FROM public.transactions_data
),
-- Đối soát từng chủ, kể cả thẻ không có giao dịch.
so_huu AS (
    SELECT COUNT(*) FILTER (WHERE u.id IS NULL OR s.client_id IS NULL
                            OR u.num_credit_cards IS DISTINCT FROM s.tong) AS lech
    FROM public.users_data u
    FULL JOIN (SELECT client_id, COUNT(*) AS tong FROM public.cards_data GROUP BY client_id) s
        ON u.id=s.client_id
),
-- LEFT JOIN để vẫn nhìn thấy lượt không khớp khóa.
j AS (
    SELECT COUNT(*) AS dong, SUM(t.amount) AS tong,
           COUNT(*) - COUNT(u.id) AS thieu_khach, COUNT(*) - COUNT(c.id) AS sai_chu,
           COUNT(*) - COUNT(m.mcc_id) AS thieu_mcc,
           COUNT(*) FILTER (WHERE t.transaction_datetime<c.acct_open_date) AS truoc_mo,
           COUNT(*) FILTER (WHERE t.transaction_method='Chip Transaction' AND c.has_chip IS NOT TRUE) AS sai_chip,
           COUNT(*) FILTER (WHERE t.is_after_expiry IS DISTINCT FROM
                    (DATE_TRUNC('month',t.transaction_datetime)::date > c.expires)) AS lech_han,
           SUM(t.amount) FILTER (WHERE NOT t.is_error AND t.amount>0 AND m.is_money_transfer) AS chuyen
    FROM public.transactions_data t
    LEFT JOIN public.users_data u ON u.id=t.client_id
    LEFT JOIN public.cards_data c ON c.id=t.card_id AND c.client_id=t.client_id
    LEFT JOIN public.mcc_codes m ON m.mcc_id=t.mcc
)
SELECT v.test, v.expected, v.actual,
       CASE WHEN v.actual=v.expected THEN 'PASS' ELSE 'CHECK' END AS status
FROM u CROSS JOIN c CROSS JOIN m CROSS JOIN t CROSS JOIN so_huu CROSS JOIN j
CROSS JOIN LATERAL (VALUES
    ('00 Đúng aurora_bank (1 = đúng)', 1, (current_database()='aurora_bank')::int),
    ('U01 Hồ sơ', 2000, u.dong),
    ('U02 ID khách duy nhất', 2000, u.ma),
    ('U03 Vĩ độ NULL', 45, u.thieu_lat),
    ('U04 Kinh độ NULL', 0, u.thieu_lon),
    ('U05 Tọa độ ngoài miền', 0, u.sai_mien),
    ('U06 Tổng thu nhập đầu người', 46283856, u.thu_nhap_dau_nguoi),
    ('U07 Tổng thu nhập năm', 91431764, u.thu_nhap),
    ('U08 Tổng nợ', 127419388, u.no),
    ('U09 Thiếu tiền hoặc sai tỷ số nợ', 0, u.sai_ty_so),
    ('U10 Sai hoặc thiếu nhóm điểm', 0, u.sai_nhom),
    ('C01 Thẻ', 6146, c.dong),
    ('C02 ID thẻ duy nhất', 6146, c.ma),
    ('C03 Chủ thẻ', 2000, c.chu),
    ('C04 Tổng hạn mức mọi loại', 88179698, c.tong),
    ('C05 Tổng số phát hành', 9238, c.phat_hanh),
    ('C06 Hạn mức hoặc tháng không hợp lệ', 0, c.sai),
    ('C07 Hạn mức 0', 31, c.bang_0),
    ('C08 Mở và hết hạn cùng tháng', 248, c.cung_thang),
    ('C09 Năm đổi PIN sau năm hết hạn', 268, c.pin_cu),
    ('C10 Cờ thẻ sai công thức', 0, c.lech_co),
    ('M01 Dòng MCC', 109, m.dong),
    ('M02 Mã MCC duy nhất', 109, m.ma),
    ('M03 Mô tả khác nhau', 108, m.ten),
    ('M04 Nhãn khác nhau', 109, m.nhan),
    ('M05 Mã chuyển tiền', 1, m.chuyen),
    ('M06 Sai mã, mô tả, nhãn hoặc cờ MCC', 0, m.sai),
    ('T01 Lượt giao dịch', 157224, t.dong),
    ('T02 ID giao dịch duy nhất', 157224, t.ma),
    ('T03 Khách có log', 303, t.khach),
    ('T04 Thẻ có log', 896, t.the),
    ('T05 MCC có log', 109, t.mcc),
    ('T06 Thiếu giờ, tiền hoặc sai kênh', 0, t.sai),
    ('T07 Số tháng', 34, t.thang),
    ('T08 Lượt ngoài kỳ', 0, t.ngoai_ky),
    ('T09 State NULL', 17921, t.thieu_bang),
    ('T10 ZIP NULL', 19106, t.thieu_zip),
    ('T11 Lượt lỗi', 2738, t.loi),
    ('T12 Bad PIN', 395, t.pin),
    ('T13 Lượt đa lỗi', 18, t.da_loi),
    ('T14 Địa điểm bất nhất', 138, t.dia_diem),
    ('T15 Lượt sau tháng hết hạn', 106870, t.sau_han),
    ('T16 Tiền âm gồm cả lỗi', 8184, t.am),
    ('T17 Tiền bằng 0 gồm cả lỗi', 121, t.bang_0),
    ('T18 Sai phân loại giao dịch hoặc cờ', 0, t.lech_co),
    ('J01 Lệch số thẻ hoặc thiếu chủ', 0, so_huu.lech),
    ('J02 Dòng sau JOIN', 157224, j.dong),
    ('J03 Thiếu khách', 0, j.thieu_khach),
    ('J04 Thiếu thẻ đúng chủ', 0, j.sai_chu),
    ('J05 Thiếu MCC', 0, j.thieu_mcc),
    ('J06 Lượt trước tháng mở', 0, j.truoc_mo),
    ('J07 Chip trên thẻ không xác nhận có chip', 0, j.sai_chip),
    ('J08 Cờ sau hạn lệch với danh mục', 0, j.lech_han),
    ('F01 Tổng có dấu gồm lỗi', 6874483.49, t.tong),
    ('F02 Tổng sau JOIN', 6874483.49, j.tong),
    ('F03 Chi dương không ghi lỗi', 7533887.55, t.chi),
    ('F04 Hoàn có dấu không ghi lỗi', -827183.00, t.hoan),
    ('F05 Chi ròng không ghi lỗi', 6706704.55, t.rong),
    ('F06 Chuyển tiền dương không ghi lỗi', 575740.00, j.chuyen)
) AS v(test,expected,actual)
ORDER BY status, test;
