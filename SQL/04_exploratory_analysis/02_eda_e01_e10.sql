-- Aurora Bank | Phase 06 | 10 câu EDA chính thức | Chỉ đọc
-- Chọn từng khối SELECT hoặc WITH đến hết dấu chấm phẩy, F5 trong aurora_bank.
-- Chi = tiền dương không ghi lỗi, gồm cả chuyển tiền. Toàn kỳ 01/2022–10/2024 trừ E02.

-- E01. Tháng nào có nhiều lượt và giá trị chi cao?
SELECT DATE_TRUNC('month', transaction_datetime)::date AS thang,
       COUNT(*) AS luot_thu,
       COUNT(*) FILTER (WHERE NOT is_error AND amount > 0) AS luot_chi,
       SUM(amount) FILTER (WHERE NOT is_error AND amount > 0) AS chi,
       SUM(amount) FILTER (WHERE NOT is_error) AS chi_rong
FROM public.transactions_data
GROUP BY thang
ORDER BY thang;

-- E02. So cùng kỳ tháng 1–10. Mỗi khách chỉ đếm một lần trong từng năm.
SELECT EXTRACT(YEAR FROM transaction_datetime)::int AS nam,
       COUNT(DISTINCT client_id) AS khach,
       COUNT(*) AS luot_chi,
       ROUND(COUNT(*)::numeric / COUNT(DISTINCT client_id), 2) AS luot_moi_khach,
       ROUND(AVG(amount), 2) AS gia_tri_moi_luot,
       SUM(amount) AS chi
FROM public.transactions_data
WHERE NOT is_error AND amount > 0
  AND EXTRACT(MONTH FROM transaction_datetime) <= 10
GROUP BY nam
ORDER BY nam;

-- E03. Chia toàn bộ hồ sơ thành 5 nhóm bằng nhau từ thu nhập thấp tới cao.
WITH nhom AS (
    SELECT yearly_income, total_debt, credit_score,
           NTILE(5) OVER (ORDER BY yearly_income, id) AS bac
    FROM public.users_data
)
SELECT bac, COUNT(*) AS khach,
       MIN(yearly_income) AS tu_muc, MAX(yearly_income) AS den_muc,
       ROUND(AVG(total_debt), 2) AS no_tb,
       ROUND(AVG(credit_score), 1) AS diem_tb
FROM nhom
GROUP BY bac
ORDER BY bac;

-- E04. Cần bao nhiêu khách để đạt 80% tổng chi? Gộp trước, xếp hạng sau.
WITH khach AS (
    SELECT client_id, SUM(amount) AS chi
    FROM public.transactions_data
    WHERE NOT is_error AND amount > 0
    GROUP BY client_id
), luy_ke AS (
    SELECT ROW_NUMBER() OVER (ORDER BY chi DESC, client_id) AS hang,
           SUM(chi) OVER (ORDER BY chi DESC, client_id) AS chi_luy_ke,
           SUM(chi) OVER () AS tong_chi
    FROM khach
)
SELECT COUNT(*) AS so_khach,
       MIN(hang) FILTER (WHERE chi_luy_ke >= 0.8 * tong_chi) AS can_de_dat_80,
       ROUND(100.0 * MIN(hang) FILTER (WHERE chi_luy_ke >= 0.8 * tong_chi)
             / COUNT(*), 2) AS ty_le_khach_pct
FROM luy_ke;

-- E05. So theo loại thẻ. Trung bình chỉ xét thẻ có chi trong kỳ.
WITH theo_the AS (
    SELECT card_id, COUNT(*) AS luot, SUM(amount) AS chi
    FROM public.transactions_data
    WHERE NOT is_error AND amount > 0
    GROUP BY card_id
)
SELECT c.card_type, COUNT(*) AS so_the, COUNT(t.card_id) AS the_co_chi,
       SUM(t.luot) AS luot_chi, ROUND(AVG(t.luot), 2) AS luot_tb_the,
       SUM(t.chi) AS tong_chi, ROUND(AVG(t.chi), 2) AS chi_tb_the
FROM public.cards_data c
LEFT JOIN theo_the t ON t.card_id = c.id
GROUP BY c.card_type
ORDER BY tong_chi DESC;

-- E06. Top 10 MCC theo tổng chi và đóng góp từng kênh.
WITH nganh AS (
    SELECT mcc, SUM(amount) AS chi,
           SUM(CASE WHEN transaction_method = 'Chip Transaction' THEN amount ELSE 0 END) AS chip,
           SUM(CASE WHEN transaction_method = 'Swipe Transaction' THEN amount ELSE 0 END) AS swipe,
           SUM(CASE WHEN transaction_method = 'Online Transaction' THEN amount ELSE 0 END) AS online
    FROM public.transactions_data
    WHERE NOT is_error AND amount > 0
    GROUP BY mcc
)
SELECT m.mcc_label, n.chi, n.chip, n.swipe, n.online,
       ROUND(100 * n.chi / SUM(n.chi) OVER (), 2) AS ty_trong_pct
FROM nganh n JOIN public.mcc_codes m ON m.mcc_id = n.mcc
ORDER BY n.chi DESC, n.mcc
LIMIT 10;

-- E07. Trong nhóm có log, mỗi người có bao nhiêu thẻ và bao nhiêu thẻ có chi?
WITH su_dung AS (
    SELECT client_id, COUNT(DISTINCT card_id) FILTER (
        WHERE NOT is_error AND amount > 0
    ) AS the_co_chi
    FROM public.transactions_data
    GROUP BY client_id
)
SELECT u.num_credit_cards AS the_so_huu, COUNT(*) AS tong_khach,
       COUNT(s.client_id) AS khach_co_log,
       ROUND(AVG(s.the_co_chi), 2) AS tb_the_co_chi,
       ROUND(100.0 * AVG(s.the_co_chi) / NULLIF(u.num_credit_cards, 0), 2) AS ty_le_the_pct
FROM public.users_data u
LEFT JOIN su_dung s ON s.client_id = u.id
GROUP BY u.num_credit_cards
ORDER BY the_so_huu;

-- E08. Phân phối RFM theo khách có chi. R đo ngày lịch đến 31/10/2024.
WITH rfm AS (
    SELECT client_id,
           DATE '2024-10-31' - MAX(transaction_datetime)::date AS r,
           COUNT(*) AS f, SUM(amount) AS m
    FROM public.transactions_data
    WHERE NOT is_error AND amount > 0
    GROUP BY client_id
)
SELECT COUNT(*) AS khach,
       PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY r) AS r_p50,
       PERCENTILE_DISC(0.9) WITHIN GROUP (ORDER BY r) AS r_p90,
       PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY f) AS f_p50,
       PERCENTILE_DISC(0.9) WITHIN GROUP (ORDER BY f) AS f_p90,
       PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY m) AS m_p50,
       PERCENTILE_DISC(0.9) WITHIN GROUP (ORDER BY m) AS m_p90
FROM rfm;

-- E09. Tỷ số nợ trên thu nhập năm. Đã nhân 100, không nhân lần nữa.
SELECT credit_score_bucket, COUNT(*) AS khach,
       ROUND(AVG(yearly_income), 2) AS thu_nhap_tb,
       ROUND(AVG(debt_to_annual_income) * 100, 2) AS no_tb_pct,
       ROUND(100 * PERCENTILE_DISC(0.5) WITHIN GROUP (
           ORDER BY debt_to_annual_income
       ), 2) AS no_p50_pct
FROM public.users_data
GROUP BY credit_score_bucket
ORDER BY MIN(credit_score);

-- E10. Mẫu số gồm mọi lượt thử trong từng cặp kênh và loại thẻ.
SELECT t.transaction_method, c.card_type, COUNT(*) AS luot_thu,
       COUNT(*) FILTER (WHERE t.is_error) AS loi,
       ROUND(100.0 * COUNT(*) FILTER (WHERE t.is_error) / COUNT(*), 3) AS loi_pct,
       COUNT(*) FILTER (WHERE t.is_bad_pin) AS pin,
       ROUND(100.0 * COUNT(*) FILTER (WHERE t.is_bad_pin) / COUNT(*), 3) AS pin_pct
FROM public.transactions_data t
JOIN public.cards_data c ON c.id = t.card_id AND c.client_id = t.client_id
GROUP BY t.transaction_method, c.card_type
ORDER BY loi_pct DESC, luot_thu DESC;
