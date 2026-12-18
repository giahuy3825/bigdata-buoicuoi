# Nhận xét kết quả thực hành KTL1 – Big Data (CT6)
Sinh viên: Tăng Gia Huy – MSSV: 2001230313 – STT: 14 – Ca 7-12

## Câu 1b – Giải thích số block HDFS
Tệp `elearning_logs.csv` có kích thước **27.062.120 byte** (≈ **25,81 MiB**); khi nạp với kích thước block **8.388.608 byte = 8 MiB** (kích thước block mà đề gọi là 8 MB), HDFS chia thành đúng **4 block** (`ceil(27.062.120 / 8.388.608) = 4`, gồm 3 block đầu mỗi block `8.388.608 byte` và block cuối `1.896.296 byte`), trạng thái `HEALTHY` với `replication=1`.

## Câu 4 – Nhận xét kết quả Câu 3a và Câu 3b
Top 12 phản ánh thao tác cấu hình, chạy lệnh và xử lý lỗi; từ "chạy" xuất hiện 7.541 lần.
Tách âm tiết làm rời từ ghép; có thể cải tiến bằng nhận diện cụm "cấu hình", "kiểm tra".
Ba giờ có tỷ lệ lỗi cao nhất là 21h: 8,89%; 20h: 6,43%; 22h: 4,70%.
Tải tăng vào buổi tối có thể gây nghẽn; cần đối chiếu log máy chủ để xác nhận.
Đề xuất tăng tài nguyên, cân bằng tải và giãn lịch nộp bài trong khung 20h–22h.
Làm sạch loại 9.429/500.000 dòng (1,89%); các nhóm lỗi có giao nhau (40 dòng trùng hai lỗi).
Trên phần có timestamp và status xác định, Top 3 trước/sau lọc vẫn là 21h, 20h, 22h.
Có 1.000 dòng sai timestamp không gán được giờ; tỷ lệ loại nhỏ vẫn có thể gây thiên lệch.
