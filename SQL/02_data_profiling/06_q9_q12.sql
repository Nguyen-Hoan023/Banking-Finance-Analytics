-- Aurora Bank | Khách hàng, thẻ và khoảng nghỉ | F5 từng khối trong aurora_bank
-- Chỉ đọc. Dữ liệu đã kiểm tra đến hết 31/10/2024. Một log gồm cả lượt lỗi.
-- A. Q9 | Mở tài khoản trước tháng 10/2022, không có log trong tệp.
-- Nếu tháng mở trùng tháng biên thì cần ngày chính xác. Bản này không có ca biên.
WITH danh_muc AS (
    SELECT c.id, c.client_id,
           to_date(c.acct_open_date, 'Mon-YY') AS mo,
           to_date(c.expires, 'Mon-YY') AS het_han,
           t.card_id IS NOT NULL AS co_log
    FROM public.cards_data c
    LEFT JOIN (SELECT DISTINCT card_id FROM public.transactions_data) t
           ON c.id = t.card_id
), nhom AS (
    SELECT *, bool_or(co_log) OVER (PARTITION BY client_id) AS chu_co_log
    FROM danh_muc
)
SELECT co_log, chu_co_log, count(*) AS so_the,
       count(DISTINCT client_id) AS so_chu,
       max(mo) AS thang_mo_muon_nhat,
       count(*) FILTER (WHERE mo < DATE '2022-10-01') AS mo_hon_2_nam,
       count(*) FILTER (WHERE het_han < DATE '2024-10-01') AS han_truoc_thang_10
FROM nhom
GROUP BY co_log, chu_co_log
ORDER BY co_log, chu_co_log;

-- B. Q12 | Một dòng mỗi khách có log. So ngày lịch, không cộng thời gian sau log cuối.
-- So cả hai định nghĩa để nhận ra khách còn thử giao dịch nhưng không có chi dương.
WITH luot AS (
    SELECT client_id, to_date(split_part("date", ' ', 1), 'MM/DD/YY') AS ngay,
           amount > 0 AND nullif(trim(errors), '') IS NULL AS co_chi
    FROM public.transactions_data
), ngay_khach AS (
    SELECT 'Moi log' AS kieu, client_id, ngay FROM luot
    UNION ALL
    SELECT 'Chi duong khong loi', client_id, ngay FROM luot WHERE co_chi
), khoang AS (
    SELECT kieu, client_id, ngay,
           ngay - lag(ngay) OVER (PARTITION BY kieu, client_id ORDER BY ngay) AS nghi
    FROM ngay_khach
), khach AS (
    SELECT kieu, client_id, max(nghi) AS nghi_dai_nhat,
           DATE '2024-10-31' - max(ngay) AS ngay_tu_lan_cuoi
    FROM khoang
    GROUP BY kieu, client_id
)
SELECT kieu, count(*) AS so_khach,
       count(*) FILTER (WHERE nghi_dai_nhat > 30) AS tung_nghi_tren_30,
       max(nghi_dai_nhat) AS ky_nghi_dai_nhat,
       count(*) FILTER (WHERE ngay_tu_lan_cuoi >= 30) AS vang_30_ngay_cuoi,
       max(ngay_tu_lan_cuoi) AS xa_nhat_den_ngay_chot
FROM khach
GROUP BY kieu;

-- C. Chủ thẻ có còn chi bằng thẻ khác khi thẻ này vắng trong 30 ngày cuối?
WITH luot AS (
    SELECT card_id, client_id, to_date(split_part("date", ' ', 1), 'MM/DD/YY') AS ngay,
           amount, errors
    FROM public.transactions_data
), the AS (
    SELECT card_id, client_id, max(ngay) AS cuoi,
           max(ngay) FILTER (WHERE amount > 0 AND nullif(trim(errors),'') IS NULL) AS lan_chi,
           count(*) AS so_luot
    FROM luot GROUP BY card_id, client_id
), chu AS (
    SELECT *, max(lan_chi) OVER (PARTITION BY client_id) AS lan_chi_cua_chu
    FROM the
)
SELECT c.card_type, count(*) AS so_the,
       count(*) FILTER (WHERE lan_chi IS NOT NULL) AS tung_chi,
       count(*) FILTER (WHERE lan_chi_cua_chu >= DATE '2024-10-02') AS chu_chi_the_khac,
       count(*) FILTER (WHERE cuoi < DATE '2024-09-02') AS vang_60_ngay,
       count(*) FILTER (WHERE cuoi < DATE '2024-08-03') AS vang_90_ngay,
       count(*) FILTER (WHERE so_luot <= 5) AS toi_da_5_luot,
       count(*) FILTER (WHERE to_date(c.expires,'Mon-YY') < DATE '2024-10-01') AS han_cu
FROM chu a
JOIN public.cards_data c ON c.id = a.card_id
WHERE cuoi < DATE '2024-10-02'
GROUP BY c.card_type;

-- D. So sánh thẻ vắng và có log trong 30 ngày cuối.
-- Cùng xuất phát từ nhóm từng có log trước 02/10. Mỗi thẻ một phiếu.
-- Lỗi ở thời điểm cuối không cho biết nguyên nhân. Đếm riêng thời điểm có nhiều log.
WITH luot AS (
    SELECT card_id, to_date(split_part("date",' ',1),'MM/DD/YY')
           + split_part("date",' ',2)::time AS luc,
           nullif(trim(errors),'') AS loi
    FROM public.transactions_data
), the AS (
    SELECT card_id, max(luc) FILTER (WHERE luc < DATE '2024-10-02') AS moc,
           max(luc) >= DATE '2024-10-02' AS co_log_30
    FROM luot GROUP BY card_id
), cuoi AS (
    SELECT a.card_id, a.co_log_30, count(*) AS so_luot,
           bool_or(l.loi IS NOT NULL) AS gap_loi,
           bool_or(l.loi LIKE '%Bad PIN%') AS gap_pin
    FROM the a JOIN luot l ON a.card_id = l.card_id AND a.moc = l.luc
    GROUP BY a.card_id, a.co_log_30
)
SELECT co_log_30, count(*) AS so_the,
       count(*) FILTER (WHERE so_luot > 1) AS trung_gio,
       count(*) FILTER (WHERE gap_loi) AS co_loi_lan_cuoi,
       count(*) FILTER (WHERE gap_pin) AS co_pin_lan_cuoi
FROM cuoi GROUP BY co_log_30;

-- E. Kiểm tra nhóm vắng 30 ngày ở mốc cũ có xuất hiện trở lại không.
-- Ba khoảng tách biệt. Từng có log, vắng 02/09–01/10, rồi kiểm tra 02–31/10.
WITH the AS (
    SELECT card_id,
           bool_or(ngay < DATE '2024-09-02') AS co_truoc,
           bool_or(ngay BETWEEN DATE '2024-09-02' AND DATE '2024-10-01') AS co_trong,
           bool_or(ngay >= DATE '2024-10-02') AS co_sau
    FROM (SELECT card_id, to_date(split_part("date",' ',1),'MM/DD/YY') AS ngay
          FROM public.transactions_data) t
    GROUP BY card_id
)
SELECT count(*) AS the_vang, count(*) FILTER (WHERE co_sau) AS xuat_hien_lai
FROM the WHERE co_truoc AND NOT co_trong;

-- F. Tách vắng chi khỏi vắng log trong 30 ngày cuối.
WITH luot AS (
    SELECT card_id, client_id, to_date(split_part("date",' ',1),'MM/DD/YY') AS ngay,
           amount, nullif(trim(errors),'') AS loi
    FROM public.transactions_data
), the AS (
    SELECT card_id, client_id,
           max(ngay) FILTER (WHERE amount > 0 AND loi IS NULL) AS chi_cuoi,
           count(*) FILTER (WHERE ngay >= DATE '2024-10-02') AS luot,
           count(*) FILTER (WHERE ngay >= DATE '2024-10-02' AND loi IS NOT NULL) AS loi,
           count(*) FILTER (WHERE ngay >= DATE '2024-10-02' AND amount < 0 AND loi IS NULL) AS hoan
    FROM luot GROUP BY card_id, client_id
), chu AS (
    SELECT *, max(chi_cuoi) OVER (PARTITION BY client_id) AS chi_cuoi_chu
    FROM the
)
SELECT count(*) AS the_vang_chi, count(DISTINCT client_id) AS so_chu,
       count(*) FILTER (WHERE luot = 0) AS vang_ca_log,
       sum(loi) AS luot_loi, sum(hoan) AS luot_hoan,
       count(*) FILTER (WHERE chi_cuoi_chu >= DATE '2024-10-02') AS chu_con_chi,
       count(DISTINCT client_id) FILTER (WHERE chi_cuoi_chu >= DATE '2024-10-02') AS so_chu_con_chi
FROM chu WHERE chi_cuoi < DATE '2024-10-02';

-- G. Q12 theo 720 giờ trên đồng hồ nguồn, không quy đổi múi giờ.
-- Muốn xem từng khách trong môi trường nội bộ, thay SELECT cuối bằng SELECT * FROM khach.
WITH luot AS (
    SELECT client_id, to_date(split_part("date",' ',1),'MM/DD/YY')
           + split_part("date",' ',2)::time AS luc,
           amount > 0 AND nullif(trim(errors),'') IS NULL AS co_chi
    FROM public.transactions_data
), lan AS (
    SELECT 'Moi log' AS kieu, client_id, luc FROM luot
    UNION ALL
    SELECT 'Chi duong khong loi', client_id, luc FROM luot WHERE co_chi
), khoang AS (
    SELECT kieu, client_id, luc,
           luc - lag(luc) OVER (PARTITION BY kieu, client_id ORDER BY luc) AS nghi
    FROM lan
), khach AS (
    SELECT kieu, client_id, max(nghi) AS nghi_max, max(luc) AS lan_cuoi
    FROM khoang GROUP BY kieu, client_id
)
SELECT kieu, count(*) FILTER (WHERE nghi_max > interval '720 hours') AS tung_nghi,
       max(nghi_max) AS dai_nhat,
       count(*) FILTER (WHERE nghi_max > interval '720 hours'
                        AND lan_cuoi >= DATE '2024-10-02') AS tung_nghi_va_da_quay_lai_30_ngay_cuoi
FROM khach GROUP BY kieu;

-- H. Chỉ các khách có lịch sử và đã vắng log ít nhất 30 ngày tính đến cuối 31/10.
WITH luot AS (
    SELECT client_id, card_id, to_date(split_part("date",' ',1),'MM/DD/YY')
           + split_part("date",' ',2)::time AS luc, nullif(trim(errors),'') AS loi
    FROM public.transactions_data
), khach AS (
    SELECT client_id, max(luc) AS cuoi, count(*) AS luot, count(DISTINCT card_id) AS so_the
    FROM luot GROUP BY client_id
)
SELECT DATE '2024-10-31' - k.cuoi::date AS ngay_vang, k.luot, k.so_the,
       count(*) AS so_log_cung_moc, count(l.loi) AS so_loi_cuoi
FROM khach k JOIN luot l ON k.client_id = l.client_id AND k.cuoi = l.luc
WHERE k.cuoi < DATE '2024-10-02'
GROUP BY k.client_id, k.cuoi, k.luot, k.so_the ORDER BY ngay_vang;

-- I. Dấu hiệu chọn mẫu theo ID và độ phủ VIP. Top 10% trên toàn danh mục.
WITH ho_so AS (
    SELECT id, birth_year, ntile(10) OVER (
           ORDER BY replace(yearly_income,'$','')::numeric DESC NULLS LAST, id) AS nhom
    FROM public.users_data
), ky AS (
    SELECT client_id, to_date(split_part("date",' ',1),'MM/DD/YY') AS ngay,
           amount > 0 AND nullif(trim(errors),'') IS NULL AS chi
    FROM public.transactions_data
), tan_suat AS (
    SELECT client_id, count(DISTINCT date_trunc('month',ngay::timestamp))
           FILTER (WHERE chi AND ngay >= DATE '2023-11-01') AS so_thang
    FROM ky GROUP BY client_id
)
SELECT count(*) FILTER (WHERE id >= 500) AS id_tu_500,
       count(t.client_id) FILTER (WHERE id >= 500) AS co_log_tu_500,
       count(*) FILTER (WHERE birth_year >= 1997) AS sinh_tu_1997,
       count(t.client_id) FILTER (WHERE birth_year >= 1997) AS gen_z_co_log,
       count(*) FILTER (WHERE nhom = 1) AS top_10,
       count(t.client_id) FILTER (WHERE nhom = 1) AS top_co_log,
       count(*) FILTER (WHERE nhom = 1 AND so_thang = 12) AS top_du_12_thang
FROM ho_so h LEFT JOIN tan_suat t ON t.client_id = h.id;

-- J. Giá trị ghi nhận theo loại thẻ và 5 MCC cao nhất, tách chuyển tiền khi diễn giải.
WITH chi AS (
    SELECT t.card_id, t.mcc, t.amount FROM public.transactions_data t
    WHERE amount > 0 AND nullif(trim(errors),'') IS NULL
)
SELECT 'The' AS nhom, c.card_type AS ten, sum(t.amount) AS so_tien
FROM chi t JOIN public.cards_data c ON c.id = t.card_id GROUP BY c.card_type
UNION ALL
(SELECT 'MCC', m.mcc_id || ' ' || m.description, sum(t.amount)
 FROM chi t JOIN public.mcc_codes m ON m.mcc_id = t.mcc
 GROUP BY m.mcc_id, m.description ORDER BY sum(t.amount) DESC LIMIT 5);

-- K. Đối chiếu nhịp giao dịch trước khi vắng. Cùng một khách, tính trên mọi thẻ.
WITH luot AS (
    SELECT client_id, to_date(split_part("date",' ',1),'MM/DD/YY')
           + split_part("date",' ',2)::time AS luc, nullif(trim(errors),'') AS loi
    FROM public.transactions_data
), nhip AS (
    SELECT *, luc - lag(luc) OVER (PARTITION BY client_id ORDER BY luc) AS nghi,
           max(luc) OVER (PARTITION BY client_id) AS cuoi
    FROM luot
)
SELECT DATE '2024-10-31' - cuoi::date AS ngay_vang, max(nghi) AS nghi_dai_nhat_truoc_do,
       count(*) FILTER (WHERE luc > cuoi - interval '30 days') AS luot_30_ngay_toi_moc_cuoi,
       count(loi) FILTER (WHERE luc > cuoi - interval '30 days') AS loi_trong_ky_do
FROM nhip WHERE cuoi < DATE '2024-10-02'
GROUP BY client_id, cuoi ORDER BY ngay_vang;

-- L. Mỗi lượt Bad PIN là một mốc. Chỉ xét thời điểm muộn hơn trên cùng thẻ.
WITH luot AS (
    SELECT id, card_id, client_id, to_date(split_part("date",' ',1),'MM/DD/YY')
           + split_part("date",' ',2)::time AS luc, nullif(trim(errors),'') AS loi, amount
    FROM public.transactions_data
), pin AS (
    SELECT p.id, p.client_id, p.card_id,
           bool_or(s.loi LIKE '%Bad PIN%') AS lap,
           bool_or(s.amount > 0 AND s.loi IS NULL) AS co_chi
    FROM luot p LEFT JOIN luot s ON p.card_id = s.card_id
         AND s.luc > p.luc AND s.luc <= p.luc + interval '24 hours'
    WHERE p.loi LIKE '%Bad PIN%' AND p.luc < TIMESTAMP '2024-10-31 00:00'
    GROUP BY p.id, p.client_id, p.card_id
)
SELECT count(*) AS so_moc, count(DISTINCT client_id) AS khach,
       count(DISTINCT card_id) AS the, count(*) FILTER (WHERE lap) AS lap_24h,
       count(*) FILTER (WHERE co_chi) AS co_chi_24h
FROM pin;

-- M. Tăng trưởng cùng kỳ, không dùng 10 tháng so với cả năm.
WITH luot AS (
    SELECT to_date(split_part("date",' ',1),'MM/DD/YY') AS ngay, amount,
           nullif(trim(errors),'') AS loi
    FROM public.transactions_data
)
SELECT extract(year FROM ngay) AS nam, count(*) AS so_luot_trong_tep,
       sum(amount) FILTER (WHERE amount > 0 AND loi IS NULL
                           AND extract(month FROM ngay) <= 10) AS chi_10_thang
FROM luot GROUP BY nam ORDER BY nam;
