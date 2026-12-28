-- Aurora Bank | 4.3–4.5 | Chọn từng câu và nhấn F5 trong aurora_bank.
-- 1. Có tháng nào thiếu dữ liệu hoặc giảm mạnh số khách và thẻ?
-- Bước 8 đã kiểm tra định dạng ngày M/D/YY HH:MI.
SELECT to_char(to_date(split_part("date", ' ', 1), 'MM/DD/YY'), 'YYYY-MM') AS thang,
       count(*) AS luot,
       count(DISTINCT client_id) AS khach,
       count(DISTINCT card_id) AS the
FROM public.transactions_data
GROUP BY thang
ORDER BY thang;

-- 2. Phân loại tiền theo trạng thái lỗi trước khi cộng chi tiêu.
SELECT CASE WHEN nullif(trim(errors), '') IS NULL THEN 'Không ghi lỗi'
            ELSE 'Có lỗi' END AS trang_thai,
       CASE WHEN amount > 0 THEN 'Dương'
            WHEN amount < 0 THEN 'Âm'
            WHEN amount = 0 THEN 'Bằng 0'
            ELSE 'Thiếu' END AS nhom_tien,
       count(*) AS luot, sum(amount) AS tong_tien
FROM public.transactions_data
GROUP BY trang_thai, nhom_tien
ORDER BY trang_thai, nhom_tien;

-- 3. Mỗi dòng là một lượt. Một lượt có thể có nhiều lỗi.
SELECT use_chip AS kenh, count(*) AS luot,
       count(nullif(trim(errors), '')) AS co_loi,
       count(*) FILTER (WHERE errors LIKE '%,%') AS nhieu_loi,
       count(*) FILTER (WHERE errors LIKE '%Bad PIN%') AS loi_pin,
       round(100.0 * count(*) FILTER (WHERE errors LIKE '%Bad PIN%')
             / count(*), 3) AS pct_pin
FROM public.transactions_data
GROUP BY use_chip;

-- 4. Có thể dùng địa điểm để phân tích giao dịch nhiều bang không?
SELECT use_chip AS kenh,
       count(*) FILTER (WHERE merchant_city = 'ONLINE') AS online_city,
       count(*) - count(nullif(trim(merchant_state), '')) AS thieu_state,
       count(*) - count(nullif(trim(zip), '')) AS thieu_zip
FROM public.transactions_data
GROUP BY use_chip;

-- 5. Mỗi mã MCC có một mô tả riêng không?
SELECT count(*) AS so_dong, count(DISTINCT mcc_id) AS so_ma,
       count(DISTINCT nullif(trim(description), '')) AS so_mo_ta,
       count(*) - count(nullif(trim(description), '')) AS thieu_mo_ta
FROM public.mcc_codes;

-- 6. Mô tả nào dùng chung cho nhiều mã? Chỉ chạy trên danh mục MCC.
SELECT trim(description) AS mo_ta, string_agg(mcc_id, ', ' ORDER BY mcc_id) AS cac_ma
FROM public.mcc_codes
GROUP BY trim(description)
HAVING count(*) > 1;

-- 7. Giữ đủ khách, kể cả người không xuất hiện trong nhật ký giao dịch.
SELECT count(*) AS tong_khach,
       count(t.client_id) AS co_log,
       count(*) - count(t.client_id) AS khong_log
FROM public.users_data u
LEFT JOIN (SELECT DISTINCT client_id FROM public.transactions_data) t
       ON t.client_id = u.id;

-- 8. Ghép đủ 4 bảng có mất lượt, nhân tiền hoặc sai chủ thẻ không?
SELECT count(*) AS so_dong, count(DISTINCT t.id) AS so_id,
       sum(t.amount) AS tong_co_dau,
       count(*) - count(u.id) AS thieu_khach,
       count(*) - count(c.id) AS thieu_the_dung_chu,
       count(*) - count(m.mcc_id) AS thieu_mcc
FROM public.transactions_data t
LEFT JOIN public.users_data u ON u.id = t.client_id
LEFT JOIN public.cards_data c ON c.id = t.card_id AND c.client_id = t.client_id
LEFT JOIN public.mcc_codes m ON m.mcc_id = t.mcc;
