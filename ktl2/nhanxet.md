# Nhận xét kết quả thực hành KTL2 – Big Data (CT6)
Sinh viên: Tăng Gia Huy – MSSV: 2001230313 – STT: 14 – Ca 7-12

## Câu 1a – Giải thích số block HDFS
Tệp `shop_transactions.csv` có kích thước **12.318.078 byte** (≈ **11,75 MiB**); khi nạp với kích thước block **4.194.304 byte = 4 MiB** (tương ứng kích thước block đề gọi là 4 MB), HDFS chia thành đúng **3 block** (`ceil(12.318.078 / 4.194.304) = 3`, gồm 2 block đầu mỗi block `4.194.304 byte` và block cuối `3.929.470 byte`), trạng thái `HEALTHY` với `replication=1`.

## Câu 4 – Nhận xét kết quả Câu 2 và Câu 3
1. Về số lượng bán, Top 3 là Grocery (488.611), Beauty (183.600), Clothing (180.398); khu vực nổi bật là asia (29,97% giao dịch, doanh thu TB 234,12 USD).
2. Xếp hạng theo doanh thu lại khác hẳn: Electronics dẫn đầu (41,84 triệu USD, giá TB 352,25 USD) và Home đứng thứ hai (21,05 triệu USD) dù số lượng bán thấp hơn Grocery (giá TB chỉ 9,76 USD).
3. Mô hình Logistic Regression đạt accuracy 60,15% (local) và 60,29% (cluster), cao gấp ~3,9 lần mức đoán luôn lớp phổ biến nhất Grocery (75.209/489.093 ≈ 15,38%).
4. Một số loại vẫn dễ nhầm vì phân bố đơn giá và số lượng chồng lấp (như Beauty 34,64 USD, Toys 44,16 USD, Clothing 59,51 USD) trong khi chỉ có 3 đặc trưng đầu vào và ranh giới tuyến tính.
5. Thời gian huấn luyện trên YARN cluster (31,50 giây) chậm hơn local[*] (20,22 giây) khoảng 11,28 giây (chậm hơn ~56%).
6. Nguyên nhân: trên cụm giả phân tán 1 máy với dữ liệu nhỏ (~11,5 MiB), YARN tốn thêm chi phí cấp phát container, truyền thông mạng và tuần tự hóa tác vụ, còn local[*] chạy trực tiếp trong một tiến trình JVM.
