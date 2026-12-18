# Nhật ký thực hiện (Worklog) – KTL1 Big Data CT6
- **Họ và tên:** Tăng Gia Huy | **MSSV:** 2001230313 | **STT:** 14 | **Lớp:** CT6 | **Ca:** 7-12
- **Môi trường:** Ubuntu 22.04 LTS, Hadoop 3.3.6 (Pseudo-distributed 1 node), Apache Spark 3.5.1 (trên YARN), Apache Pig 0.17.0 (MapReduce mode)

## 1. Tiến độ thực hiện từng câu
| Hạng mục | Bắt đầu | Kết thúc | Nội dung chính & Kết quả |
|---|---|---|---|
| Chuẩn bị & Câu 1a | 13:00 | 13:12 | Cấu hình `core-site.xml`, `hdfs-site.xml`, format NameNode, chạy `start-dfs.sh`, kiểm tra `jps` (NameNode, DataNode, SecondaryNameNode) và `hdfs dfsadmin -report` (1 Live datanode). |
| Câu 1b | 13:12 | 13:20 | Tạo `/ktl1/2001230313/input`, nạp 4 tệp dữ liệu (`elearning_logs.csv` với `-D dfs.blocksize=8388608`), kiểm tra `hdfs fsck` xác nhận đúng 4 block, trạng thái `HEALTHY`. |
| Câu 2a | 13:20 | 13:28 | Cấu hình `yarn-site.xml`, `mapred-site.xml`, chạy `start-yarn.sh` và `mapred --daemon start historyserver`, kiểm tra Web UI `:8088` hiển thị 1 Active Node. |
| Câu 2b | 13:28 | 13:38 | Chạy kiểm thử `spark-submit --master yarn pi.py 10` (`Pi is roughly 3.145520`) và Pig đọc 3 dòng đầu `courses.csv`, xác nhận cả 2 ứng dụng `FINISHED` trên `:8088`. |
| Câu 3a | 13:38 | 13:50 | Hoàn thiện 3 phần TODO trong `q3a_wordcount.py` (broadcast stopwords, tách từ regex Unicode, `reduceByKey`, `takeOrdered`), chạy trên YARN thu 106.931 từ (72 từ khác nhau), lưu `/ktl1/2001230313/q3a_top12`. |
| Câu 3b | 13:50 | 14:04 | Viết `q3b.pig` (làm sạch 500.000 → 490.571 dòng, thống kê 24 giờ, tìm Top 3 giờ cao điểm lỗi 21h/20h/22h), chạy `pig -x mapreduce -param MSSV=2001230313 q3b.pig` thành công sau 1 phút 42 giây. |
| Câu 4 & Câu 5 | 14:04 | 14:15 | Tải toàn bộ `/ktl1/2001230313/` về `ketqua/`, viết `nhanxet.md`, `worklog.md`, chụp ảnh kiểm tra cấu trúc thư mục nộp bài và hoàn thiện báo cáo Word. |

## 2. Các lỗi thực tế gặp phải & Cách khắc phục
1. **Lỗi hiển thị ký tự tiếng Việt UTF-8 thành dấu `?` trong Pig và PySpark:**
   - *Hiện tượng:* Khi chạy lệnh Pig đọc `courses.csv` ở Câu 2b, tên môn học tiếng Việt bị lỗi font (`Nh?p m?n Big Data`) và PySpark không đọc/in đúng dấu tiếng Việt.
   - *Nguyên nhân:* Môi trường shell Ubuntu chưa đặt locale UTF-8 mặc định (`LANG`/`LC_ALL` đang ở `POSIX`).
   - *Khắc phục:* Thiết lập `export LANG=C.UTF-8`, `export LC_ALL=C.UTF-8`, `export PYTHONIOENCODING=utf-8` trong môi trường chạy, sau đó chạy lại Pig và Spark thì tiếng Việt hiển thị chính xác (`Nhập môn Big Data`, `Lập trình Python`, các từ Top 12 có dấu đầy đủ).
2. **Lỗi cú pháp Pig 0.17 khi tính tỷ lệ lỗi trong khối `FOREACH` lồng nhau:**
   - *Hiện tượng:* Lần chạy đầu `q3b.pig` thoát ngay sau ~0,7 giây mà không sinh thư mục đầu ra trên HDFS do lỗi parser với câu lệnh gán biến vô hướng `tot = COUNT_STAR(...)` bên trong `FOREACH` lồng nhau và toán tử `IN ('login','view',...)`.
   - *Nguyên nhân:* Apache Pig 0.17 không hỗ trợ gán biến vô hướng trực tiếp trong nested `FOREACH` và không hỗ trợ toán tử `IN` chuẩn SQL cho chuỗi `action`.
   - *Khắc phục:* Viết lại điều kiện lọc `action` bằng phép so sánh `==` kết hợp `OR`, đồng thời tách bước thống kê theo giờ thành 2 quan hệ riêng biệt (`q3b_hour_agg` để đếm `tong_luot`, `so_loi` và `q3b_hour_rate` để tính `ty_le_loi` làm tròn 2 chữ số thập phân). Chạy lại `q3b.pig` thành công (`Success!`) và sinh đủ 3 thư mục `q3b_count`, `q3b_hour`, `q3b_peak`.
