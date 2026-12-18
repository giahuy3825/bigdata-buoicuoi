# Nhật ký thực hiện (Worklog) – KTL1 Big Data CT6
- **Họ và tên:** Tăng Gia Huy | **MSSV:** 2001230313 | **STT:** 14 | **Lớp:** CT6 | **Ca học:** Ca 7-12
- **Môi trường thực tế (đã xác minh):** Ubuntu 22.04 LTS, Hadoop 3.3.6 (Pseudo-distributed 1 node), Apache Spark 3.5.3 (xác nhận qua `spark-submit --version`, Scala 2.12.18, OpenJDK 1.8.0_514), Apache Pig 0.17.0.
- **Múi giờ & phiên chạy:** Ghi theo giờ Việt Nam (**GMT+7 = UTC + 7**); ảnh chụp hệ thống hiển thị theo **UTC (+0000 / GMT)**. Quá trình thực thi sử dụng các phiên container độc lập chạy nối tiếp hoặc song song (ghi rõ ở cột Phiên), vì vậy mốc giờ của phiên chạy Câu 3b (Phiên 2) diễn ra song song với Phiên 1 (Câu 1a–2b).

## 1. Tiến độ thực hiện (đối chiếu đúng mốc log thực tế)
| Hạng mục | Phiên chạy | Giờ Việt Nam (GMT+7) | Mốc log hệ thống (UTC) | Nội dung thực hiện & Kết quả |
|---|---|---|---|---|
| Câu 1a – HDFS | Phiên 1 | 13:22:09 – 13:22:26 | 06:22:09 – 06:22:26 | Cấu hình `core-site.xml`, `hdfs-site.xml`, format NameNode (`06:22:09`), `start-dfs.sh`, kiểm tra `jps` và `hdfs dfsadmin -report` (`06:22:26`, 1 Live datanode). |
| Câu 1b – Nạp dữ liệu & fsck | Phiên 1 | 13:22:27 – 13:22:37 | 06:22:27 – 06:22:37 | Tạo `/ktl1/2001230313/input`, nạp 4 tệp (`elearning_logs.csv` với `-D dfs.blocksize=8388608`), `hdfs fsck` (`06:22:37`) xác nhận 4 block `HEALTHY`. |
| Câu 2a – YARN & HistoryServer | Phiên 1 | xấp xỉ 13:23 – 13:24 | xấp xỉ 06:23 – 06:24 | Cấu hình `yarn-site.xml`, `mapred-site.xml`, chạy `start-yarn.sh` và `mapred --daemon start historyserver`, kiểm tra `:8088` (1 Active Node). |
| Câu 2b (lần chạy đầu) | Phiên 1 | 13:24:17 – 13:24:41 | 06:24:17 – 06:24:41 | Chạy `pi.py 10` (`Pi is roughly 3.145520`) và Pig `LOAD`/`LIMIT 3`/`DUMP`; phát hiện `:8088` chỉ hiện 1 app `SPARK` và kết quả Pig còn dòng tiêu đề. |
| Câu 3b – Apache Pig (`q3b.pig`) | Phiên 2 (song song) | 13:21:56 – 13:23:38 | 06:21:56 – 06:23:38 | Chạy trên container độc lập đã nạp sẵn dữ liệu HDFS: `pig -x mapreduce -param MSSV=2001230313 q3b.pig` thành công (`Success!`, `1 phút 42 giây`), sinh `q3b_count` (500.000 → 490.571), `q3b_hour` (24 giờ), `q3b_peak` (21h, 20h, 22h). |
| Câu 3a – Spark RDD (`q3a_wordcount.py`) | Phiên 3 | xấp xỉ 13:34 – 13:35 | xấp xỉ 06:34 – 06:35 | Hoàn thiện 3 TODO và chạy `spark-submit --master yarn q3a_wordcount.py 2001230313`, thu 106.931 từ sau lọc, 72 từ khác nhau, lưu `/ktl1/2001230313/q3a_top12` (`06:35 UTC`). |
| Bổ sung Câu 1b & Câu 2b | Phiên 4 | 13:57:35 – 14:00:30 | 06:57:35 – 07:00:30 | Xác minh `spark-submit --version` (`3.5.3`, `06:57:35`); chụp lại `c1b_1` (`06:57`) không cắt dòng lệnh; chạy lại `pi.py 10` (`06:59:39–06:59:53`, `Pi is roughly 3.141160`) và Pig `-x mapreduce -N` với `SET pig.auto.local.enabled false;` + lọc `course_id MATCHES 'C[0-9]+'` (`06:59:59–07:00:30`), xuất đúng 3 môn `C101`–`C103` và đủ Spark + 2 job MapReduce (`FINISHED`/`SUCCEEDED`) trên `:8088`. |
| Câu 4 – Viết nhận xét | Cục bộ | xấp xỉ 14:01 – 14:05 | — | Đối chiếu dữ liệu `elearning_logs.csv`, xác minh 9.429 dòng bị loại (40 dòng giao nhau giữa các nhóm lỗi), viết và đồng bộ `nhanxet.md` với khung Câu 4. |
| Câu 5 – Tổng hợp & đóng gói | Cục bộ | xấp xỉ 14:05 – 14:15 | — | Hoàn thiện `worklog.md`, cập nhật file Word (giữ nguyên 28 bảng, 15 ảnh), chụp `c5_2`, nén và kiểm tra toàn vẹn tệp `KTL1_14_2001230313_TangGiaHuy_Ca7-12.rar`. |

## 2. Các lỗi / tình huống thực tế đã gặp và cách xử lý
1. **Lỗi hiển thị ký tự tiếng Việt UTF-8 thành dấu `?` trong Pig và PySpark:**
   - *Hiện tượng:* Khi đọc `courses.csv` ở lần chạy đầu, tên môn học tiếng Việt bị thay bằng dấu `?` (`Nh?p m?n Big Data`).
   - *Cách xử lý:* Thiết lập biến môi trường UTF-8 (`LANG=C.UTF-8`, `LC_ALL=C.UTF-8`, `PYTHONIOENCODING=utf-8`), sau đó chạy lại Pig và Spark thì toàn bộ tiếng Việt có dấu hiển thị chính xác (`Nhập môn Big Data`, `Lập trình Python`, `Cấu trúc dữ liệu và giải thuật`).
2. **Pig Câu 2b không xuất hiện trên YARN ResourceManager (`:8088`) và còn dòng tiêu đề:**
   - *Hiện tượng:* Ở lần chạy đầu, lệnh `pig -x mapreduce -e "c = LOAD ...; c3 = LIMIT c 3; DUMP c3;"` in 1 dòng tiêu đề kèm 2 môn học, còn `:8088` chỉ có `Apps Completed = 1` (`PythonPi`, loại `SPARK`), không thấy job `MAPREDUCE` của Pig.
   - *Cách xử lý:* Chạy lại bằng `pig -x mapreduce -N`, đặt `SET pig.auto.local.enabled false;` và lọc `FILTER c BY course_id MATCHES 'C[0-9]+'` trước `LIMIT c_data 3`. Kết quả in đúng 3 bản ghi môn học (`C101`–`C103`) và `:8088` hiển thị đủ `PythonPi` (`SPARK`) cùng 2 job `PigLatin:c2b_pig.pig` (`MAPREDUCE`) ở trạng thái `FINISHED` / `SUCCEEDED`.
3. **Kịch bản `q3b.pig` ở lần viết đầu thoát sớm không sinh thư mục kết quả:**
   - *Hiện tượng:* Lần thử đầu tiên `q3b.pig` kết thúc sau ~0,7 giây mà chưa tạo 3 thư mục đầu ra trên HDFS khi viết gộp lọc danh sách `action` và tính tỷ lệ lỗi trong cùng một bước `FOREACH`.
   - *Cách xử lý:* Viết điều kiện lọc `action` tường minh với `==` kết hợp `OR`, đồng thời tách riêng `q3b_hour_agg` (đếm tổng lượt/số lỗi) và `q3b_hour_rate` (tính tỷ lệ phần trăm làm tròn 2 chữ số thập phân). Chạy lại thành công (`Success!`, `1 phút 42 giây`) và sinh đủ `q3b_count`, `q3b_hour`, `q3b_peak`.
