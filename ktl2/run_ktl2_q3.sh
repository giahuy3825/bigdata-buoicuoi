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

echo "=== Prepare ~/ktl2 inside container ==="
docker cp "$ROOT_DIR/ktl2" ktl1-node:/home/hadoopuser/ktl2
docker exec ktl1-node chown -R hadoopuser:hadoopuser /home/hadoopuser/ktl2

echo "=== Start HDFS & YARN ==="
run_u "hdfs namenode -format -force >/dev/null 2>&1"
run_u "start-dfs.sh && hdfs dfsadmin -safemode wait"
run_u "start-yarn.sh && mapred --daemon start historyserver"
sleep 6

run_u "hdfs dfs -mkdir -p /ktl2/$MSSV/q2a_clean"
run_u "hdfs dfs -put ~/ktl2/q2a_clean_part.csv /ktl2/$MSSV/q2a_clean/part-m-00000"
run_u "hdfs dfs -mkdir -p /spark-jars && hdfs dfs -put -f ~/spark/jars/*.jar /spark-jars/" >/dev/null 2>&1

echo "=== [3c-1] Run q3_lr.py in local[*] mode ==="
{
  echo "\$ cd ~/ktl2 && spark-submit --master \"local[*]\" q3_lr.py $MSSV local"
  run_u "cd ~/ktl2 && spark-submit --master 'local[*]' q3_lr.py $MSSV local 2>/tmp/q3_local.err"
} | tee "$LOG_DIR/c3c_1.log"

if [ "$(wc -l < "$LOG_DIR/c3c_1.log")" -le 1 ]; then
  echo "=== q3_local stderr ==="
  run_u "tail -n 40 /tmp/q3_local.err"
fi

echo "=== [3c-2] Run q3_lr.py in YARN cluster mode ==="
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

run_u "hdfs dfs -get /ktl2/$MSSV/q3_local /results/ketqua/ && hdfs dfs -get /ktl2/$MSSV/q3_cluster /results/ketqua/"
echo "=== KTL2 Q3 FINISHED ==="
