-- Aurora Bank | EDA 6.1–6.7 | Chỉ đọc. Chọn từng khối đến dấu chấm phẩy rồi F5.
-- A1. Tháng nào có biến động? Đối chiếu tổng 34 tháng.
SELECT date_trunc('month',transaction_datetime)::date AS thang,
       count(*) AS luot_thu,
       count(*) FILTER (WHERE is_error) AS loi,
       sum(amount) FILTER (WHERE NOT is_error AND amount > 0) AS chi,
       -sum(amount) FILTER (WHERE NOT is_error AND amount < 0) AS hoan,
       sum(amount) FILTER (WHERE NOT is_error) AS rong
FROM public.transactions_data
GROUP BY thang ORDER BY thang;

-- A2. So cùng kỳ tháng 1–10. Tách số khách, tần suất và giá trị mỗi lượt chi.
SELECT extract(year FROM transaction_datetime)::int AS nam,
       count(DISTINCT client_id) AS khach,
       count(*) AS luot_chi,
       round(count(*)::numeric / count(DISTINCT client_id),2) AS luot_moi_khach,
       round(avg(amount),2) AS gia_tri_moi_luot,
       sum(amount) AS chi
FROM public.transactions_data
WHERE NOT is_error AND amount > 0
  AND extract(month FROM transaction_datetime) <= 10
GROUP BY nam ORDER BY nam;

-- A3. Xu hướng có thay đổi khi tách chuyển tiền và tính hoàn?
WITH ky AS (
    SELECT extract(year FROM t.transaction_datetime)::int AS nam,
           sum(t.amount) FILTER (WHERE t.amount > 0) AS chi,
           sum(t.amount) FILTER (WHERE t.amount > 0 AND m.is_money_transfer) AS chuyen,
           -sum(t.amount) FILTER (WHERE t.amount < 0) AS hoan,
           sum(t.amount) AS rong
    FROM public.transactions_data t
    JOIN public.mcc_codes m ON m.mcc_id=t.mcc
    WHERE NOT t.is_error AND extract(month FROM t.transaction_datetime) <= 10
    GROUP BY nam
)
SELECT nam, chi, chi-lag(chi) OVER (ORDER BY nam) AS lech_chi,
       round(100*(chi / NULLIF(lag(chi) OVER (ORDER BY nam),0)-1),3) AS yoy_pct,
       chuyen, chi-chuyen AS chi_tru_4829, hoan, rong
FROM ky ORDER BY nam;

-- A4. So lại trên cùng khách có chi ở cả hai kỳ.
WITH kh AS (
    SELECT client_id,
           sum(amount) FILTER (WHERE transaction_datetime < DATE '2024-01-01') AS y23,
           sum(amount) FILTER (WHERE transaction_datetime >= DATE '2024-01-01') AS y24
    FROM public.transactions_data
    WHERE NOT is_error AND amount>0
      AND transaction_datetime >= DATE '2023-01-01'
      AND extract(month FROM transaction_datetime)<=10
    GROUP BY client_id
)
SELECT CASE WHEN y23 IS NULL THEN 'Chi co chi nam 2024'
            WHEN y24 IS NULL THEN 'Chi co chi nam 2023'
            ELSE 'Ca hai ky' END AS nhom,
       count(*) AS khach, sum(y23) AS chi_2023, sum(y24) AS chi_2024,
       sum(coalesce(y24,0)-coalesce(y23,0)) AS dong_gop
FROM kh GROUP BY nhom ORDER BY nhom;

-- B1. Khách có log có đại diện cho danh mục theo nhóm điểm không?
WITH log_khach AS (
    SELECT DISTINCT client_id FROM public.transactions_data
)
SELECT u.credit_score_bucket AS nhom, count(*) AS ho_so,
       count(l.client_id) AS co_log,
       round(100.0*count(l.client_id)/count(*),2) AS bao_phu_pct,
       round(avg(u.yearly_income),2) AS thu_nhap_tb
FROM public.users_data u LEFT JOIN log_khach l ON u.id=l.client_id
GROUP BY u.credit_score_bucket ORDER BY min(u.credit_score);

-- B2. Top thu nhập toàn danh mục. Chi 12 tháng cuối theo khách trước khi lấy trung bình.
WITH ho_so AS (
    SELECT id, ntile(10) OVER (ORDER BY yearly_income DESC, id) AS bac
    FROM public.users_data
), chi AS (
    SELECT client_id, sum(amount) AS tien,
           count(DISTINCT date_trunc('month',transaction_datetime)) AS thang
    FROM public.transactions_data
    WHERE NOT is_error AND amount>0 AND transaction_datetime>=DATE '2023-11-01'
    GROUP BY client_id
)
SELECT h.bac=1 AS top_10_pct, count(*) AS ho_so, count(c.client_id) AS co_chi,
       count(*) FILTER (WHERE c.thang=12) AS du_12_thang,
       round(avg(c.tien),2) AS chi_tb_nguoi_co_chi,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY c.tien)::numeric,2) AS trung_vi
FROM ho_so h LEFT JOIN chi c ON h.id=c.client_id
GROUP BY h.bac=1;

-- C1. Top ngành theo giá trị, xem thêm số khách, lượt và tỷ trọng.
SELECT m.mcc_label, count(DISTINCT t.client_id) AS khach, count(*) AS luot,
       round(avg(t.amount),2) AS gia_tri_tb, sum(t.amount) AS chi,
       round(100*sum(t.amount)/sum(sum(t.amount)) OVER (),2) AS ty_trong_pct
FROM public.transactions_data t JOIN public.mcc_codes m ON m.mcc_id=t.mcc
WHERE NOT t.is_error AND t.amount>0
GROUP BY m.mcc_label ORDER BY chi DESC LIMIT 10;

-- C2. Mùa cuối năm theo bang merchant Mỹ. Không có tháng 11–12/2024.
SELECT merchant_state AS bang,
       sum(amount) FILTER (WHERE extract(year FROM transaction_datetime)=2022) AS nam_2022,
       sum(amount) FILTER (WHERE extract(year FROM transaction_datetime)=2023) AS nam_2023
FROM public.transactions_data
WHERE NOT is_error AND amount>0 AND extract(month FROM transaction_datetime)>=11
  AND merchant_city <> 'ONLINE' AND merchant_state IN
  ('AL','AK','AZ','AR','CA','CO','CT','DE','FL','GA','HI','ID','IL','IN','IA','KS','KY','LA',
   'ME','MD','MA','MI','MN','MS','MO','MT','NE','NV','NH','NJ','NM','NY','NC','ND','OH','OK',
   'OR','PA','RI','SC','SD','TN','TX','UT','VT','VA','WA','WV','WI','WY')
GROUP BY merchant_state ORDER BY sum(amount) DESC LIMIT 10;

-- D1. Đưa giao dịch về một dòng mỗi thẻ trước khi ghép danh mục.
WITH chi AS (
    SELECT card_id, sum(amount) AS tien
    FROM public.transactions_data WHERE NOT is_error AND amount>0
    GROUP BY card_id
)
SELECT c.card_type, count(*) AS danh_muc, count(x.card_id) AS the_co_chi,
       sum(x.tien) AS chi, round(avg(x.tien),2) AS chi_tb_the_co_chi
FROM public.cards_data c LEFT JOIN chi x ON x.card_id=c.id
GROUP BY c.card_type ORDER BY chi DESC;

-- D2. So Credit và Debit trong cùng nhóm khách có chi cả hai loại, tách Prepaid.
WITH kh AS (
    SELECT t.client_id,
       sum(t.amount) FILTER (WHERE c.card_type='Credit') AS cr,
       sum(t.amount) FILTER (WHERE c.card_type='Debit') AS db
    FROM public.transactions_data t JOIN public.cards_data c ON t.card_id=c.id
    WHERE NOT t.is_error AND t.amount>0 GROUP BY t.client_id
)
SELECT count(*) AS khach, count(*) FILTER (WHERE cr>db) AS credit_cao_hon,
       count(*) FILTER (WHERE db>cr) AS debit_cao_hon,
       sum(cr) AS chi_credit, sum(db) AS chi_debit
FROM kh WHERE cr IS NOT NULL AND db IS NOT NULL;

-- E1. Chỉ phân nhóm người từng có log. Tính theo ngày lịch.
WITH kh AS (
    SELECT client_id, DATE '2024-10-31'-max(transaction_datetime)::date AS ngay_vang
    FROM public.transactions_data GROUP BY client_id
)
SELECT CASE WHEN ngay_vang<30 THEN '01 Duoi 30'
            WHEN ngay_vang<60 THEN '02 Tu 30 den 59'
            WHEN ngay_vang<90 THEN '03 Tu 60 den 89'
            ELSE '04 Tu 90' END AS nhom, count(*) AS khach
FROM kh GROUP BY nhom ORDER BY nhom;

-- E2. Thẻ từng chi nhưng vắng chi từ 02/10, chủ còn chi thẻ khác không?
WITH theo_the AS (
    SELECT client_id, card_id, max(transaction_datetime) AS cuoi
    FROM public.transactions_data WHERE NOT is_error AND amount>0
    GROUP BY client_id, card_id
), theo_chu AS (
    SELECT *, max(cuoi) OVER (PARTITION BY client_id) AS cuoi_chu FROM theo_the
)
SELECT cuoi_chu>=DATE '2024-10-02' AS chu_con_chi,
       count(*) AS so_the, count(DISTINCT client_id) AS so_chu
FROM theo_chu WHERE cuoi<DATE '2024-10-02' GROUP BY chu_con_chi;

-- F1. So trung bình và trung vị để kiểm tra ảnh hưởng của thu nhập rất thấp.
SELECT credit_score_bucket, count(*) AS khach,
       round(avg(debt_to_annual_income)*100,2) AS no_thu_nhap_tb_pct,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY debt_to_annual_income)::numeric*100,2) AS trung_vi_pct,
       count(*) FILTER (WHERE total_debt=0) AS no_0
FROM public.users_data GROUP BY credit_score_bucket ORDER BY min(credit_score);

-- G1. Lỗi theo kênh và loại thẻ.
SELECT t.transaction_method, c.card_type, count(*) AS luot,
       count(*) FILTER (WHERE t.is_error) AS loi,
       count(*) FILTER (WHERE t.is_bad_pin) AS pin,
       round(100.0*count(*) FILTER (WHERE t.is_bad_pin)/count(*),3) AS pin_pct
FROM public.transactions_data t JOIN public.cards_data c ON c.id=t.card_id
GROUP BY t.transaction_method,c.card_type ORDER BY pin_pct DESC;

-- G2. Độ nhạy khi loại các lượt sau tháng hết hạn ghi nhận.
SELECT is_after_expiry, count(*) AS luot_chi, sum(amount) AS chi,
       round(100*sum(amount)/sum(sum(amount)) OVER (),2) AS ty_trong_pct
FROM public.transactions_data WHERE NOT is_error AND amount>0
GROUP BY is_after_expiry;
