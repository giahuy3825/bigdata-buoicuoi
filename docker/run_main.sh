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
      --user-data-dir="$tmp_prof" --window-size=1440,900 --virtual-time-budget=6000 \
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

echo "=== [1a] Format NameNode & Start HDFS ==="
{
  echo "\$ hdfs namenode -format"
  run_u "hdfs namenode -format -force 2>&1 | tail -n 8"
  echo "\$ start-dfs.sh"
  run_u "start-dfs.sh"
  sleep 6
  run_u "hdfs dfsadmin -safemode wait"
  echo "\$ jps"
  run_u "jps"
} | tee "$LOG_DIR/c1a_1.log"

{
  echo "\$ hdfs dfsadmin -report"
  run_u "hdfs dfsadmin -report"
} | tee "$LOG_DIR/c1a_2.log"

echo "=== [1b] Upload 4 data files (elearning_logs.csv with 8MB blocksize) ==="
{
  echo "\$ hdfs dfs -mkdir -p /ktl1/$MSSV/input"
  run_u "hdfs dfs -mkdir -p /ktl1/$MSSV/input"
  echo "\$ hdfs dfs -put ~/ktl1/courses.csv ~/ktl1/forum_posts.txt ~/ktl1/stopwords_vi.txt /ktl1/$MSSV/input/"
  run_u "hdfs dfs -put ~/ktl1/courses.csv ~/ktl1/forum_posts.txt ~/ktl1/stopwords_vi.txt /ktl1/$MSSV/input/"
  echo "\$ hdfs dfs -D dfs.blocksize=8388608 -put ~/ktl1/elearning_logs.csv /ktl1/$MSSV/input/"
  run_u "hdfs dfs -D dfs.blocksize=8388608 -put ~/ktl1/elearning_logs.csv /ktl1/$MSSV/input/"
  echo "\$ hdfs dfs -ls -h /ktl1/$MSSV/input"
  run_u "hdfs dfs -ls -h /ktl1/$MSSV/input"
} | tee "$LOG_DIR/c1b_1.log"

{
  echo "\$ hdfs fsck /ktl1/$MSSV/input/elearning_logs.csv -files -blocks"
  run_u "hdfs fsck /ktl1/$MSSV/input/elearning_logs.csv -files -blocks"
} | tee "$LOG_DIR/c1b_2.log"

echo "=== [2a] Start YARN & JobHistoryServer ==="
run_u "start-yarn.sh && mapred --daemon start historyserver"
sleep 6
run_u "jps"
capture_web "http://localhost:8088/cluster" "$SHOT_DIR/c2a_1.png"

# Upload spark jars to HDFS once for fast YARN execution
run_u "hdfs dfs -mkdir -p /spark-jars && hdfs dfs -put -f ~/spark/jars/*.jar /spark-jars/" >/dev/null 2>&1

echo "=== [2b] Spark pi.py 10 on YARN & Pig courses.csv (3 rows) ==="
{
  echo "\$ spark-submit --master yarn ~/spark/examples/src/main/python/pi.py 10"
  run_u "spark-submit --master yarn ~/spark/examples/src/main/python/pi.py 10 2>/tmp/pi.err"
} | tee "$LOG_DIR/c2b_1.log"

{
  echo "\$ pig -x mapreduce -e \"c = LOAD '/ktl1/$MSSV/input/courses.csv' USING PigStorage(','); c3 = LIMIT c 3; DUMP c3;\""
  run_u "pig -x mapreduce -e \"c = LOAD '/ktl1/$MSSV/input/courses.csv' USING PigStorage(','); c3 = LIMIT c 3; DUMP c3;\" 2>/tmp/pig_c2b.err"
} | tee "$LOG_DIR/c2b_2.log"

capture_web "http://localhost:8088/cluster" "$SHOT_DIR/c2b_3.png"

echo "=== [3a] Run q3a_wordcount.py on YARN ==="
{
  echo "\$ cd ~/ktl1 && spark-submit --master yarn q3a_wordcount.py $MSSV"
  run_u "cd ~/ktl1 && spark-submit --master yarn q3a_wordcount.py $MSSV 2>/tmp/q3a.err"
} | tee "$LOG_DIR/c3a_2.log"

{
  echo "\$ hdfs dfs -ls /ktl1/$MSSV/q3a_top12"
  run_u "hdfs dfs -ls /ktl1/$MSSV/q3a_top12"
  echo "\$ hdfs dfs -cat /ktl1/$MSSV/q3a_top12/part-*"
  run_u "hdfs dfs -cat /ktl1/$MSSV/q3a_top12/part-*"
} | tee "$LOG_DIR/c3a_3.log"

# Download HDFS outputs for ketqua/
run_u "hdfs dfs -get /ktl1/$MSSV/input /results/ketqua/ && hdfs dfs -get /ktl1/$MSSV/q3a_top12 /results/ketqua/"
echo "=== VM1 (ktl1-main) FINISHED ==="
