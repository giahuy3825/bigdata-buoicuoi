#!/usr/bin/env bash
set -u

MSSV="2001230313"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RES_DIR="$ROOT_DIR/results_cluster"
LOG_DIR="$RES_DIR/logs"
SHOT_DIR="$RES_DIR/screenshots"

mkdir -p "$LOG_DIR" "$SHOT_DIR"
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

echo "=== Verify Spark version ==="
run_u "spark-submit --version 2>&1 | head -n 10" | tee "$LOG_DIR/spark_version.txt"

echo "=== Start HDFS & Upload 4 input files (c1b_1) ==="
run_u "hdfs namenode -format -force >/dev/null 2>&1"
run_u "start-dfs.sh && hdfs dfsadmin -safemode wait"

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

echo "=== Start YARN & JobHistoryServer ==="
run_u "start-yarn.sh && mapred --daemon start historyserver"
sleep 6
run_u "hdfs dfs -mkdir -p /spark-jars && hdfs dfs -put -f ~/spark/jars/*.jar /spark-jars/" >/dev/null 2>&1

echo "=== [2b-1] Spark pi.py 10 on YARN ==="
{
  echo "\$ spark-submit --master yarn ~/spark/examples/src/main/python/pi.py 10"
  run_u "spark-submit --master yarn ~/spark/examples/src/main/python/pi.py 10 2>/tmp/pi.err"
} | tee "$LOG_DIR/c2b_1.log"

echo "=== [2b-2] Pig on YARN with Direct Fetch disabled (-N) ==="
run_u "cat << 'EOF' > /tmp/c2b_pig.pig
SET pig.auto.local.enabled false;
c = LOAD '/ktl1/$MSSV/input/courses.csv'
    USING PigStorage(',')
    AS (
        course_id:chararray,
        course_name:chararray,
        faculty:chararray,
        credits:int
    );
c_data = FILTER c BY course_id MATCHES 'C[0-9]+';
c3 = LIMIT c_data 3;
DUMP c3;
EOF"

{
  echo "\$ pig -x mapreduce -N -f /tmp/c2b_pig.pig"
  echo "SET pig.auto.local.enabled false;"
  echo "c = LOAD '/ktl1/$MSSV/input/courses.csv' USING PigStorage(',') AS (course_id:chararray, course_name:chararray, faculty:chararray, credits:int);"
  echo "c_data = FILTER c BY course_id MATCHES 'C[0-9]+';"
  echo "c3 = LIMIT c_data 3; DUMP c3;"
  run_u "pig -x mapreduce -N -f /tmp/c2b_pig.pig 2>/tmp/pig_c2b.err"
} | tee "$LOG_DIR/c2b_2.log"

echo "=== Check YARN application list ==="
run_u "yarn application -list -appStates ALL" | tee "$LOG_DIR/yarn_apps.txt"

sleep 3
echo "=== [2b-3] Capture ResourceManager :8088 at 1920x1080 ==="
capture_web "http://localhost:8088/cluster" "$SHOT_DIR/c2b_3.png"
echo "=== FIX C2B FINISHED ==="
