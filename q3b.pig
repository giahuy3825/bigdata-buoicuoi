-- q3b.pig – Câu 3b: Làm sạch và phân tích lỗi truy cập theo giờ bằng Apache Pig
-- Chạy: pig -x mapreduce -param MSSV=2001230313 q3b.pig

raw = LOAD '/ktl1/$MSSV/input/elearning_logs.csv'
    USING PigStorage(',') AS (
        user_id:chararray,
        course_id:chararray,
        timestamp:chararray,
        action:chararray,
        duration_sec:int,
        device:chararray,
        status:int
    );

-- Bỏ dòng tiêu đề
data_no_hdr = FILTER raw BY user_id != 'user_id';

-- (1) Đếm số dòng trước làm sạch
g_raw = GROUP data_no_hdr ALL;
cnt_before = FOREACH g_raw GENERATE 'truoc_lam_sach' AS trang_thai, COUNT_STAR(data_no_hdr) AS so_dong;

-- Lọc đồng thời 5 điều kiện R1..R5
cleaned = FILTER data_no_hdr BY
    (timestamp IS NOT NULL AND TRIM(timestamp) MATCHES '\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}:\\d{2}')
    AND (action IS NOT NULL AND (
        LOWER(TRIM(action)) == 'view' OR
        LOWER(TRIM(action)) == 'download' OR
        LOWER(TRIM(action)) == 'quiz' OR
        LOWER(TRIM(action)) == 'submit' OR
        LOWER(TRIM(action)) == 'forum'
    ))
    AND (duration_sec IS NOT NULL AND duration_sec >= 1 AND duration_sec <= 7200)
    AND (status IS NOT NULL)
    AND (user_id IS NOT NULL AND TRIM(user_id) != '')
    AND (course_id IS NOT NULL AND TRIM(course_id) != '');

-- (1) Đếm số dòng sau làm sạch và ghép bằng UNION
g_clean = GROUP cleaned ALL;
cnt_after = FOREACH g_clean GENERATE 'sau_lam_sach' AS trang_thai, COUNT_STAR(cleaned) AS so_dong;
q3b_count = UNION cnt_before, cnt_after;
STORE q3b_count INTO '/ktl1/$MSSV/q3b_count' USING PigStorage(',');

-- (2) Thống kê theo giờ (0-23): số lượt truy cập, số lượt lỗi (status >= 400), tỷ lệ lỗi (%)
hourly_proj = FOREACH cleaned GENERATE
    (int)SUBSTRING(TRIM(timestamp), 11, 13) AS hour,
    (status >= 400 ? 1L : 0L) AS is_err;

g_hour = GROUP hourly_proj BY hour;
q3b_hour_agg = FOREACH g_hour GENERATE
    group AS hour,
    COUNT_STAR(hourly_proj) AS total_requests,
    SUM(hourly_proj.is_err) AS error_requests;

q3b_hour_rate = FOREACH q3b_hour_agg GENERATE
    hour,
    total_requests,
    error_requests,
    ROUND_TO(100.0 * error_requests / total_requests, 2) AS error_rate_pct;

q3b_hour = ORDER q3b_hour_rate BY hour ASC;
STORE q3b_hour INTO '/ktl1/$MSSV/q3b_hour' USING PigStorage(',');

-- (3) Top 3 giờ có tỷ lệ lỗi cao nhất (sắp giảm dần theo tỷ lệ lỗi)
q3b_hour_desc = ORDER q3b_hour_rate BY error_rate_pct DESC;
q3b_peak = LIMIT q3b_hour_desc 3;
STORE q3b_peak INTO '/ktl1/$MSSV/q3b_peak' USING PigStorage(',');

