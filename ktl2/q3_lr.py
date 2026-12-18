# q3_lr.py – Câu 3: phân loại productType bằng Logistic Regression (lớp CT6)
# Chạy: spark-submit --master "local[*]" q3_lr.py <MSSV> local
#       spark-submit --master yarn       q3_lr.py <MSSV> cluster
import sys, time
from pyspark.sql import SparkSession
from pyspark.sql.types import StructType, StructField, DoubleType, IntegerType, StringType
from pyspark.ml import Pipeline
from pyspark.ml.feature import StringIndexer, OneHotEncoder, VectorAssembler, StandardScaler
from pyspark.ml.classification import LogisticRegression
from pyspark.ml.evaluation import MulticlassClassificationEvaluator

mssv, mode = sys.argv[1], sys.argv[2]
base = f"/ktl2/{mssv}"
spark = SparkSession.builder.appName(f"KTL2_Q3_LR_{mode}").getOrCreate()

schema = StructType([StructField("price", DoubleType()), StructField("quantity", IntegerType()),
                     StructField("region", StringType()), StructField("productType", StringType())])
df = spark.read.csv(f"{base}/q2a_clean", schema=schema)       # dữ liệu sạch của Câu 2a
train, test = df.randomSplit([0.75, 0.25], seed=2024)
train.cache(); test.cache()
n_train, n_test = train.count(), test.count()

lr = LogisticRegression(featuresCol="features", labelCol="label",
                        family="multinomial", maxIter=100, regParam=0.0)

# TODO 1 (Câu 3a): khai báo Pipeline gồm các bước
label_idx = StringIndexer(inputCol="productType", outputCol="label")
reg_idx = StringIndexer(inputCol="region", outputCol="regionIdx")
reg_ohe = OneHotEncoder(inputCol="regionIdx", outputCol="regionVec")
num_asm = VectorAssembler(inputCols=["price", "quantity"], outputCol="numRaw")
num_scaler = StandardScaler(inputCol="numRaw", outputCol="numZ", withMean=True, withStd=True)
feat_asm = VectorAssembler(inputCols=["numZ", "regionVec"], outputCol="features")
pipeline = Pipeline(stages=[label_idx, reg_idx, reg_ohe, num_asm, num_scaler, feat_asm, lr])

# TODO 2 (Câu 3b): huấn luyện Pipeline CHỈ trên tập train, đo thời gian của riêng lệnh fit
t0 = time.time()
model = pipeline.fit(train)
train_time = time.time() - t0

# TODO 3 (Câu 3b): dự đoán trên tập test, tính accuracy và weightedPrecision
pred = model.transform(test)
acc = MulticlassClassificationEvaluator(
    labelCol="label", predictionCol="prediction", metricName="accuracy"
).evaluate(pred)
wprec = MulticlassClassificationEvaluator(
    labelCol="label", predictionCol="prediction", metricName="weightedPrecision"
).evaluate(pred)

lines = [f"mode={mode}", f"train_rows={n_train}", f"test_rows={n_test}",
         f"accuracy={acc:.4f}", f"weighted_precision={wprec:.4f}", f"train_time_sec={train_time:.2f}"]
for s in lines:
    print(s)
spark.sparkContext.parallelize(lines, 1).saveAsTextFile(f"{base}/q3_{mode}")
spark.stop()
