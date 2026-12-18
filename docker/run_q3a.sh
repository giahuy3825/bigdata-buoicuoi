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

run_u() {
  docker exec -u hadoopuser ktl1-node bash -lc "source /etc/profile.d/ktl1.sh; $1"
}

echo "=== Start HDFS & YARN for Cau 3a ==="
run_u "hdfs namenode -format -force >/dev/null 2>&1"
run_u "start-dfs.sh && hdfs dfsadmin -safemode wait"
run_u "start-yarn.sh && mapred --daemon start historyserver"
sleep 5

run_u "hdfs dfs -mkdir -p /ktl1/$MSSV/input"
run_u "hdfs dfs -put ~/ktl1/forum_posts.txt ~/ktl1/stopwords_vi.txt /ktl1/$MSSV/input/"
run_u "hdfs dfs -mkdir -p /spark-jars && hdfs dfs -put -f ~/spark/jars/*.jar /spark-jars/" >/dev/null 2>&1

echo "=== [3a] Run q3a_wordcount.py on YARN ==="
{
  echo "\$ cd ~/ktl1 && spark-submit --master yarn q3a_wordcount.py $MSSV"
  run_u "cd ~/ktl1 && spark-submit --master yarn q3a_wordcount.py $MSSV 2>/tmp/q3a.err"
} | tee "$LOG_DIR/c3a_2.log"

if [ ! -s "$LOG_DIR/c3a_2.log" ] || [ "$(wc -l < "$LOG_DIR/c3a_2.log")" -le 1 ]; then
  echo "=== q3a stderr ==="
  run_u "tail -n 40 /tmp/q3a.err"
fi

{
  echo "\$ hdfs dfs -ls /ktl1/$MSSV/q3a_top12"
  run_u "hdfs dfs -ls /ktl1/$MSSV/q3a_top12"
  echo "\$ hdfs dfs -cat /ktl1/$MSSV/q3a_top12/part-*"
  run_u "hdfs dfs -cat /ktl1/$MSSV/q3a_top12/part-*"
} | tee "$LOG_DIR/c3a_3.log"

run_u "hdfs dfs -get /ktl1/$MSSV/q3a_top12 /results/ketqua/"
echo "=== VM (ktl1-q3a) FINISHED ==="
