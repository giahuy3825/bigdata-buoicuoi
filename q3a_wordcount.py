# q3a_wordcount.py – Câu 3a: WordCount bằng Spark RDD
# Chạy: spark-submit --master yarn q3a_wordcount.py <MSSV>
import re
import sys
from pyspark.sql import SparkSession

mssv = sys.argv[1]
base = f"/ktl1/{mssv}"
spark = SparkSession.builder.appName("KTL1_Q3a_WordCount").getOrCreate()
sc = spark.sparkContext

WORD = re.compile(r"[^\W\d_]+")   # chuỗi chỉ gồm chữ cái (kể cả chữ tiếng Việt có dấu)

# TODO 1: đọc stopwords_vi.txt từ HDFS thành tập hợp (set) và tạo biến broadcast b_stop
stop_set = set(
    sc.textFile(f"{base}/input/stopwords_vi.txt")
      .map(lambda s: s.strip().lower())
      .filter(lambda s: len(s) > 0)
      .collect()
)
b_stop = sc.broadcast(stop_set)

# TODO 2: đọc forum_posts.txt từ HDFS; chuyển chữ thường; tách từ bằng WORD.findall;
#         bỏ từ có độ dài 1 và từ dừng; đếm bằng reduceByKey -> RDD counts gồm các cặp (từ, số lần)
counts = (
    sc.textFile(f"{base}/input/forum_posts.txt")
      .flatMap(lambda line: WORD.findall(line.lower()))
      .filter(lambda w: len(w) > 1 and w not in b_stop.value)
      .map(lambda w: (w, 1))
      .reduceByKey(lambda a, b: a + b)
)

# TODO 3: lấy 12 từ nhiều nhất (bằng nhau thì xếp tăng dần theo chuỗi, so sánh mặc định của Python) -> danh sách top12
top12 = counts.takeOrdered(12, key=lambda x: (-x[1], x[0]))

print("Tổng số từ sau lọc:", counts.values().sum())
print("Số từ khác nhau:", counts.count())
for w, c in top12:
    print(w, c)
sc.parallelize([f"{w},{c}" for w, c in top12], 1).saveAsTextFile(f"{base}/q3a_top12")
spark.stop()

