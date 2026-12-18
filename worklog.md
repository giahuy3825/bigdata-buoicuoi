# Nhật ký thực hiện (Worklog) – KTL1 Big Data CT6
- **Họ và tên:** Tăng Gia Huy | **MSSV:** 2001230313 | **STT:** 14 | **Lớp:** CT6 | **Ca học:** Ca 7-12
- **Môi trường thực tế (đã xác minh):** Ubuntu 22.04 LTS, Hadoop 3.3.6 (Pseudo-distributed 1 node), Apache Spark 3.5.3 (xác nhận qua `spark-submit --version`, Scala 2.12.18, OpenJDK 1.8.0_514), Apache Pig 0.17.0.
- **Múi giờ:** Ghi theo giờ Việt Nam (**GMT+7**); các ảnh chụp hệ thống hiển thị theo **UTC (+0000 / GMT)**, chênh lệch đúng 7 giờ (`GMT+7 = UTC + 7`).

## 1. Tiến độ thực hiện (đối chiếu theo mốc log thực tế)
| Giai đoạn / Hạng mục | Mốc giờ Việt Nam (GMT+7) | Mốc log hệ thống (UTC) | Nội dung thực hiện & Kết quả |
|---|---|---|---|
| Câu 1a – HDFS | 13:22 – 13:23 | 06:22:09 – 06:22:26 | Cấu hình `core-site.xml`, `hdfs-site.xml`, format NameNode, chạy `start-dfs.sh`, kiểm tra `jps` (NameNode, DataNode, SecondaryNameNode) và `hdfs dfsadmin -report` (1 Live datanode). |
| Câu 1b – Nạp dữ liệu & fsck | 13:22 – 13:23 | 06:22:27 – 06:22:37 | Tạo `/ktl1/2001230313/input`, nạp 4 tệp (`elearning_logs.csv` với `-D dfs.blocksize=8388608`), chạy `hdfs fsck` lúc `06:22:37 GMT` xác nhận 4 block (3 block 8.388.608 B + 1 block 1.896.296 B), `HEALTHY`. |
| Câu 2a – YARN & HistoryServer | 13:23 – 13:24 | 06:23 – 06:24 | Cấu hình `yarn-site.xml`, `mapred-site.xml`, chạy `start-yarn.sh` và `mapred --daemon start historyserver`, kiểm tra Web UI `:8088` hiển thị 1 Active Node. |
| Câu 2b (lần chạy đầu) | 13:24 – 13:25 | 06:24:17 – 06:24:41 | Chạy `pi.py 10` (`Pi is roughly 3.145520`) và Pig `LOAD`/`LIMIT 3`/`DUMP`; phát hiện `:8088` chỉ hiện 1 ứng dụng Spark (`PythonPi`) và kết quả Pig còn dòng tiêu đề. |
| Câu 3b – Apache Pig (`q3b.pig`) | 13:21 – 13:23 | 06:21:56 – 06:23:38 | Chạy `pig -x mapreduce -param MSSV=2001230313 q3b.pig` thành công (`Success!`, thời lượng theo log Pig: `1 phút 42 giây`), sinh `q3b_count` (500.000 → 490.571), `q3b_hour` (24 giờ) và `q3b_peak` (21h, 20h, 22h). |
| Câu 3a – Spark RDD (`q3a_wordcount.py`) | 13:34 – 13:35 | 06:34 – 06:35 | Hoàn thiện 3 phần TODO và chạy `spark-submit --master yarn q3a_wordcount.py 2001230313`, thu 106.931 từ sau lọc, 72 từ khác nhau, lưu `/ktl1/2001230313/q3a_top12` lúc `06:35 UTC`. |
| Đợt bổ sung Câu 1b & Câu 2b | 13:57 – 14:01 | 06:57:35 – 07:00:30 | Xác minh `spark-submit --version` (`3.5.3`), chụp lại `c1b_1` không cắt dòng lệnh; chạy lại `pi.py 10` (`06:59:39–06:59:53 UTC`, kết quả `Pi is roughly 3.141160`) và chạy lại Pig bằng `pig -x mapreduce -N` với `SET pig.auto.local.enabled false;` + lọc `course_id MATCHES 'C[0-9]+'` (`06:59:59–07:00:30 UTC`), ra đúng 3 bản ghi `C101`–`C103` và đủ ứng dụng Spark + MapReduce (`FINISHED` / `SUCCEEDED`) trên `:8088`. |
| Câu 4 & Câu 5 – Hoàn thiện nộp bài | 14:01 – 14:10 | — | Đồng bộ `nhanxet.md`, `worklog.md`, cập nhật file Word, chụp lại `c5_2` trên cấu trúc thư mục cuối cùng và nén `.rar`. |

## 2. Các lỗi / tình huống thực tế đã gặp và cách xử lý
1. **Lỗi hiển thị ký tự tiếng Việt UTF-8 thành dấu `?` trong Pig và PySpark:**
   - *Hiện tượng:* Khi đọc `courses.csv` ở lần chạy đầu, tên môn học tiếng Việt bị thay bằng dấu `?` (`Nh?p m?n Big Data`).
   - *Cách xử lý:* Thiết lập biến môi trường UTF-8 (`LANG=C.UTF-8`, `LC_ALL=C.UTF-8`, `PYTHONIOENCODING=utf-8`), sau đó chạy lại Pig và Spark thì toàn bộ tiếng Việt có dấu hiển thị chính xác (`Nhập môn Big Data`, `Lập trình Python`, `Cấu trúc dữ liệu và giải thuật`).
2. **Pig Câu 2b không xuất hiện trên YARN ResourceManager (`:8088`) và còn dòng tiêu đề:**
   - *Hiện tượng:* Ở lần chạy đầu, lệnh `pig -x mapreduce -e "c = LOAD ...; c3 = LIMIT c 3; DUMP c3;"` in ra 1 dòng tiêu đề kèm 2 môn học, còn giao diện `:8088` chỉ hiển thị `Apps Completed = 1` (`PythonPi`, loại `SPARK`), không thấy job `MAPREDUCE` của Pig.
   - *Cách xử lý:* Chạy lại Pig với tùy chọn tắt Direct Fetch (`pig -x mapreduce -N`), đặt `SET pig.auto.local.enabled false;` và thêm bộ lọc `FILTER c BY course_id MATCHES 'C[0-9]+'` trước `LIMIT c_data 3`. Kết quả in đúng 3 bản ghi môn học (`C101`, `C102`, `C103`) và ResourceManager `:8088` ghi nhận đầy đủ cả ứng dụng `PythonPi` (`SPARK`) lẫn 2 job `PigLatin:c2b_pig.pig` (`MAPREDUCE`) đều ở trạng thái `FINISHED` / `SUCCEEDED`.
3. **Kịch bản `q3b.pig` ở lần viết đầu thoát sớm không sinh thư mục kết quả:**
   - *Hiện tượng:* Ở lần thử đầu tiên, `q3b.pig` kết thúc ngay sau ~0,7 giây mà không tạo 3 thư mục đầu ra trên HDFS khi viết gộp lọc danh sách `action` và tính tỷ lệ lỗi trong cùng một bước `FOREACH`.
   - *Cách xử lý:* Viết lại điều kiện lọc `action` tường minh bằng phép so sánh `==` kết hợp `OR`, đồng thời tách bước thống kê theo giờ thành 2 quan hệ riêng (`q3b_hour_agg` đếm tổng lượt/số lỗi và `q3b_hour_rate` tính tỷ lệ phần trăm làm tròn 2 chữ số thập phân). Sau khi sửa, `q3b.pig` chạy thành công (`Success!`, `1 phút 42 giây`) và tạo đầy đủ `q3b_count`, `q3b_hour`, `q3b_peak`.
