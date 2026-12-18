#!/usr/bin/env bash
set -u

MSSV="2001230313"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RES_DIR="$ROOT_DIR/results_cluster"
LOG_DIR="$RES_DIR/logs"
SHOT_DIR="$RES_DIR/screenshots"
KQ_DIR="$RES_DIR/ketqua"

mkdir -p "$LOG_DIR" "$SHOT_DIR" "$KQ_DIR"
chmod -R 777 "$RES_DIR"

CHROME_BIN="$(command -v google-chrome || command -v chromium-browser || command -v chromium || true)"

capture_web() {
  local url="$1"
  local out_png="$2"
  local tmp_prof="/tmp/chrome_prof_$$"
  rm -rf "$tmp_prof"
  if [ -n "$CHROME_BIN" ]; then
    "$CHROME_BIN" --headless=new --no-sandbox --disable-gpu --disable-dev-shm-usage --hide-scrollbars \
      --user-data-dir="$tmp_prof" --window-size=1920,1080 --virtual-time-budget=6000 \
      --screenshot="$out_png" "$url" >/dev/null 2>&1 || true
    rm -rf "$tmp_prof"
    if [ -s "$out_png" ]; then
      echo "Captured $out_png from $url ($(wc -c < "$out_png") bytes)"
    else
      echo "WARN: empty screenshot $out_png"
    fi
  fi
}

run_u() {
  docker exec -u hadoopuser ktl1-node bash -lc "source /etc/profile.d/ktl1.sh; $1"
}

echo "=== Prepare ~/ktl2 inside container ==="
docker cp "$ROOT_DIR/ktl2" ktl1-node:/home/hadoopuser/ktl2
docker exec ktl1-node chown -R hadoopuser:hadoopuser /home/hadoopuser/ktl2

echo "=== [1a] Start HDFS, jps, dfsadmin -report, put 4MB blocksize, fsck ==="
run_u "hdfs namenode -format -force >/dev/null 2>&1"
{
  echo "\$ start-dfs.sh"
  run_u "start-dfs.sh"
  sleep 6
  run_u "hdfs dfsadmin -safemode wait"
  echo "\$ jps"
  run_u "jps"
  echo "\$ hdfs dfsadmin -report"
  run_u "hdfs dfsadmin -report"
} | tee "$LOG_DIR/c1a_1.log"

{
  echo "\$ hdfs dfs -mkdir -p /ktl2/$MSSV/input"
  run_u "hdfs dfs -mkdir -p /ktl2/$MSSV/input"
  echo "\$ hdfs dfs -D dfs.blocksize=4194304 -put ~/ktl2/shop_transactions.csv /ktl2/$MSSV/input/"
  run_u "hdfs dfs -D dfs.blocksize=4194304 -put ~/ktl2/shop_transactions.csv /ktl2/$MSSV/input/"
  echo "\$ hdfs fsck /ktl2/$MSSV/input/shop_transactions.csv -files -blocks"
  run_u "hdfs fsck /ktl2/$MSSV/input/shop_transactions.csv -files -blocks"
} | tee "$LOG_DIR/c1a_2.log"

echo "=== [1b] Start YARN & JobHistoryServer, :8088, pi.py 10, Pig grunt> fs -ls ==="
run_u "start-yarn.sh && mapred --daemon start historyserver"
sleep 6
capture_web "http://localhost:8088/cluster" "$SHOT_DIR/c1b_1.png"

run_u "hdfs dfs -mkdir -p /spark-jars && hdfs dfs -put -f ~/spark/jars/*.jar /spark-jars/" >/dev/null 2>&1

{
  echo "\$ spark-submit --master yarn ~/spark/examples/src/main/python/pi.py 10"
  run_u "spark-submit --master yarn ~/spark/examples/src/main/python/pi.py 10 2>/tmp/pi.err"
} | tee "$LOG_DIR/c1b_2.log"

{
  echo "\$ pig -x mapreduce"
  echo "grunt> fs -ls /ktl2/$MSSV/input"
  run_u "printf 'fs -ls /ktl2/$MSSV/input\nquit\n' | pig -x mapreduce 2>/tmp/pig_grunt.err | grep -v '^grunt>' | sed '/^$/d'"
  echo "grunt> quit"
} | tee "$LOG_DIR/c1b_3.log"

echo "=== [2] Run q2.pig (Cau 2a, 2b, 2c) ==="
{
  echo "\$ cd ~/ktl2 && pig -x mapreduce -param MSSV=$MSSV q2.pig"
  run_u "cd ~/ktl2 && pig -x mapreduce -param MSSV=$MSSV q2.pig 2>&1 | tail -n 30"
} | tee "$LOG_DIR/c2_2.log"

{
  echo "\$ hdfs dfs -ls /ktl2/$MSSV/q2a_count"
  run_u "hdfs dfs -ls /ktl2/$MSSV/q2a_count"
  echo "\$ hdfs dfs -cat /ktl2/$MSSV/q2a_count/part-*"
  run_u "hdfs dfs -cat /ktl2/$MSSV/q2a_count/part-*"
} | tee "$LOG_DIR/c2a_1.log"

{
  echo "\$ hdfs dfs -ls /ktl2/$MSSV/q2a_clean"
  run_u "hdfs dfs -ls /ktl2/$MSSV/q2a_clean"
  echo "\$ hdfs dfs -cat /ktl2/$MSSV/q2a_clean/part-* | head -n 10"
  run_u "hdfs dfs -cat /ktl2/$MSSV/q2a_clean/part-* 2>/dev/null | head -n 10"
} | tee "$LOG_DIR/c2a_2.log"

{
  echo "\$ hdfs dfs -ls /ktl2/$MSSV/q2b_productType"
  run_u "hdfs dfs -ls /ktl2/$MSSV/q2b_productType"
  echo "\$ hdfs dfs -cat /ktl2/$MSSV/q2b_productType/part-*"
  run_u "hdfs dfs -cat /ktl2/$MSSV/q2b_productType/part-*"
} | tee "$LOG_DIR/c2b_1.log"

{
  echo "\$ hdfs dfs -ls /ktl2/$MSSV/q2b_top3"
  run_u "hdfs dfs -ls /ktl2/$MSSV/q2b_top3"
  echo "\$ hdfs dfs -cat /ktl2/$MSSV/q2b_top3/part-*"
  run_u "hdfs dfs -cat /ktl2/$MSSV/q2b_top3/part-*"
} | tee "$LOG_DIR/c2b_2.log"

{
  echo "\$ hdfs dfs -ls /ktl2/$MSSV/q2c_region"
  run_u "hdfs dfs -ls /ktl2/$MSSV/q2c_region"
  echo "\$ hdfs dfs -cat /ktl2/$MSSV/q2c_region/part-*"
  run_u "hdfs dfs -cat /ktl2/$MSSV/q2c_region/part-*"
} | tee "$LOG_DIR/c2c_1.log"

echo "=== [3] Run q3_lr.py in local[*] and YARN cluster modes ==="
{
  echo "\$ cd ~/ktl2 && spark-submit --master \"local[*]\" q3_lr.py $MSSV local"
  run_u "cd ~/ktl2 && spark-submit --master 'local[*]' q3_lr.py $MSSV local 2>/tmp/q3_local.err"
} | tee "$LOG_DIR/c3c_1.log"

if [ "$(wc -l < "$LOG_DIR/c3c_1.log")" -le 1 ]; then
  echo "=== q3_local stderr ==="
  run_u "tail -n 40 /tmp/q3_local.err"
fi

{
  echo "\$ cd ~/ktl2 && spark-submit --master yarn q3_lr.py $MSSV cluster"
  run_u "cd ~/ktl2 && spark-submit --master yarn q3_lr.py $MSSV cluster 2>/tmp/q3_cluster.err"
} | tee "$LOG_DIR/c3c_2.log"

if [ "$(wc -l < "$LOG_DIR/c3c_2.log")" -le 1 ]; then
  echo "=== q3_cluster stderr ==="
  run_u "tail -n 40 /tmp/q3_cluster.err"
fi

{
  echo "\$ hdfs dfs -ls /ktl2/$MSSV/q3_local /ktl2/$MSSV/q3_cluster"
  run_u "hdfs dfs -ls /ktl2/$MSSV/q3_local /ktl2/$MSSV/q3_cluster"
  echo "\$ hdfs dfs -cat /ktl2/$MSSV/q3_local/part-*"
  run_u "hdfs dfs -cat /ktl2/$MSSV/q3_local/part-*"
  echo "\$ hdfs dfs -cat /ktl2/$MSSV/q3_cluster/part-*"
  run_u "hdfs dfs -cat /ktl2/$MSSV/q3_cluster/part-*"
} | tee "$LOG_DIR/c3c_3.log"

echo "=== Download /ktl2/$MSSV/* from HDFS to /results/ketqua/ ==="
run_u "hdfs dfs -get /ktl2/$MSSV/* /results/ketqua/"
echo "=== KTL2 FINISHED ==="
