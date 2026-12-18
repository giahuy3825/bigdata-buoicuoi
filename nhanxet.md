# Nhận xét kết quả thực hành KTL1 – Big Data (CT6)
Sinh viên: Tăng Gia Huy – MSSV: 2001230313 – STT: 14 – Ca 7-12

## Câu 1b – Giải thích số block HDFS
Tệp `elearning_logs.csv` có kích thước 27.062.120 bytes (~25,81 MB); khi nạp với kích thước block 8 MB (8.388.608 bytes), HDFS chia thành đúng **4 block** (`ceil(27.062.120 / 8.388.608) = 4`, gồm 3 block đầy 8.388.608 bytes và 1 block cuối 1.896.296 bytes), trạng thái `HEALTHY` với `replication=1`.

## Câu 4 – Nhận xét kết quả Câu 3a và Câu 3b
1. Top 12 từ ở Câu 3a (106.931 từ sau lọc, 72 từ khác nhau) phản ánh chủ đề cấu hình hệ thống, chạy lệnh, kiểm tra và xử lý lỗi: `chạy` (7.541), `hình` (4.327), `tệp` (4.214), `cấu` (3.671), `kiểm`/`tra` (2.977), `máy` (2.887), `lỗi` (2.719).
2. Cách tách theo âm tiết đơn làm rời các từ ghép tiếng Việt (*cấu hình*, *kiểm tra*, *thành công*); hướng phân tích mở rộng có thể cải tiến bằng bộ tách từ tiếng Việt hoặc nhận diện cụm từ (n-gram) để ngữ nghĩa rõ hơn (vẫn giữ nguyên regex bắt buộc ở Câu 3a).
3. Ở Câu 3b, 3 giờ có tỷ lệ lỗi cao nhất đều tập trung vào buổi tối: **21h** (49.425 lượt, 4.393 lỗi, **8,89%**), **20h** (42.245 lượt, 2.715 lỗi, **6,43%**) và **22h** (34.994 lượt, 1.643 lỗi, **4,70%**).
4. Nguyên nhân có thể do tải truy cập tăng mạnh buổi tối gây nghẽn máy chủ hoặc cơ sở dữ liệu; đây là giả thuyết cần kiểm tra thêm log hệ thống và chỉ số hạ tầng để xác nhận.
5. Đề xuất vận hành cụ thể: tự động mở rộng tài nguyên (auto-scaling/cân bằng tải) trong khung 20h–22h, bổ sung bộ nhớ đệm (cache) và giãn lịch nộp bài/kiểm tra trực tuyến.
6. Bước làm sạch loại bỏ **9.429/500.000** dòng (**1,8858%**, khoảng **1,89%**, gồm 1.000 dòng sai timestamp, 500 dòng sai action, 6.469 dòng sai duration, 1.500 dòng lỗi/thiếu status); tỷ lệ nhỏ vẫn có thể gây thiên lệch nếu bản ghi bị loại không phân bố đều.
7. Đối chiếu trên tập bản ghi có timestamp hợp lệ và status xác định cho thấy Top 3 trước và sau lọc vẫn giữ nguyên thứ tự **21h** (8,89%), **20h** (6,43%) và **22h** (4,71% → 4,70%).
8. Tuy nhiên, cần lưu ý 1.000 dòng sai timestamp không thể phân bổ theo giờ nên kết luận vẫn cần xem xét trong phạm vi dữ liệu có mốc thời gian hợp lệ.
