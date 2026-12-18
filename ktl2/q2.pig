-- q2.pig – Câu 2: Nạp, làm sạch và phân tích dữ liệu giao dịch bán lẻ bằng Apache Pig
-- Chạy: pig -x mapreduce -param MSSV=2001230313 q2.pig

-- ============================================================
-- Câu 2a: Nạp và làm sạch
-- ============================================================
raw = LOAD '/ktl2/$MSSV/input/shop_transactions.csv'
    USING PigStorage(',') AS (
        price:double,
        quantity:int,
        customerRegion:chararray,
        productType:chararray
    );

-- Loại bỏ dòng tiêu đề (giữ nguyên toàn bộ 500.000 dòng dữ liệu kể cả dòng thiếu giá trị)
data_no_hdr = FILTER raw BY (customerRegion IS NULL OR TRIM(customerRegion) != 'customerRegion');

-- Đếm số dòng trước làm sạch
g_raw = GROUP data_no_hdr ALL;
cnt_before = FOREACH g_raw GENERATE
    'truoc_lam_sach' AS trang_thai,
    COUNT_STAR(data_no_hdr) AS so_dong;

-- Lọc dữ liệu hợp lệ và chuẩn hóa region (chữ thường, bỏ khoảng trắng hai đầu)
cleaned_raw = FILTER data_no_hdr BY
    (price IS NOT NULL AND price > 0.0)
    AND (quantity IS NOT NULL AND quantity > 0)
    AND (customerRegion IS NOT NULL AND TRIM(customerRegion) != '')
    AND (productType IS NOT NULL AND TRIM(productType) != '');

cleaned = FOREACH cleaned_raw GENERATE
    price,
    quantity,
    LOWER(TRIM(customerRegion)) AS region,
    TRIM(productType) AS productType;

STORE cleaned INTO '/ktl2/$MSSV/q2a_clean' USING PigStorage(',');

-- Đếm số dòng sau làm sạch và ghép với trước làm sạch
g_clean = GROUP cleaned ALL;
cnt_after = FOREACH g_clean GENERATE
    'sau_lam_sach' AS trang_thai,
    COUNT_STAR(cleaned) AS so_dong;

q2a_count = UNION cnt_before, cnt_after;
STORE q2a_count INTO '/ktl2/$MSSV/q2a_count' USING PigStorage(',');

-- ============================================================
-- Câu 2b: Thống kê theo loại sản phẩm (productType)
-- ============================================================
with_rev = FOREACH cleaned GENERATE
    price,
    quantity,
    region,
    productType,
    (price * quantity) AS revenue;

g_pt = GROUP with_rev BY productType;
q2b_productType = FOREACH g_pt GENERATE
    group AS productType,
    COUNT_STAR(with_rev) AS so_giao_dich,
    SUM(with_rev.quantity) AS tong_so_luong,
    ROUND_TO(AVG(with_rev.price), 2) AS don_gia_tb,
    ROUND_TO(SUM(with_rev.revenue), 2) AS tong_doanh_thu;

STORE q2b_productType INTO '/ktl2/$MSSV/q2b_productType' USING PigStorage(',');

pt_desc = ORDER q2b_productType BY tong_so_luong DESC;
q2b_top3 = LIMIT pt_desc 3;
STORE q2b_top3 INTO '/ktl2/$MSSV/q2b_top3' USING PigStorage(',');

-- ============================================================
-- Câu 2c: Thống kê theo khu vực (region)
-- ============================================================
g_reg = GROUP with_rev BY region;
reg_agg = FOREACH g_reg GENERATE
    group AS region,
    COUNT_STAR(with_rev) AS so_giao_dich,
    ROUND_TO(AVG(with_rev.revenue), 2) AS doanh_thu_tb;

reg_pct = FOREACH reg_agg GENERATE
    region,
    so_giao_dich,
    doanh_thu_tb,
    ROUND_TO(100.0 * so_giao_dich / cnt_after.so_dong, 2) AS ty_trong_pct;

q2c_region = ORDER reg_pct BY so_giao_dich DESC;
STORE q2c_region INTO '/ktl2/$MSSV/q2c_region' USING PigStorage(',');
