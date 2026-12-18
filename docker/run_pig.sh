#!/usr/bin/env bash
set -u

MSSV="2001230313"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RES_DIR="$ROOT_DIR/results_cluster"
LOG_DIR="$RES_DIR/logs"
KQ_DIR="$RES_DIR/ketqua"

mkdir -p "$LOG_DIR" "$KQ_DIR"
chmod -R 777 "$RES_DIR"

run_u() {
  docker exec -u hadoopuser ktl1-node bash -lc "source /etc/profile.d/ktl1.sh; $1"
}

echo "=== [VM2 INIT] Format & Start HDFS + YARN + JobHistoryServer ==="
run_u "hdfs namenode -format -force >/dev/null 2>&1 && start-dfs.sh"
sleep 6
run_u "hdfs dfsadmin -safemode wait && start-yarn.sh && mapred --daemon start historyserver"
sleep 5
run_u "hdfs dfs -mkdir -p /ktl1/$MSSV/input && hdfs dfs -D dfs.blocksize=8388608 -put ~/ktl1/elearning_logs.csv /ktl1/$MSSV/input/"

echo "=== [3b] Run q3b.pig on 500,000 rows in MapReduce mode ==="
{
  echo "\$ cd ~/ktl1 && pig -x mapreduce -param MSSV=$MSSV q3b.pig"
  run_u "cd ~/ktl1 && pig -x mapreduce -param MSSV=$MSSV q3b.pig >/tmp/q3b_pig.out 2>&1; tail -n 22 /tmp/q3b_pig.out"
} | tee "$LOG_DIR/c3b_2.log"

{
  echo "\$ hdfs dfs -ls /ktl1/$MSSV/q3b_count"
  run_u "hdfs dfs -ls /ktl1/$MSSV/q3b_count"
  echo "\$ hdfs dfs -cat /ktl1/$MSSV/q3b_count/part-*"
  run_u "hdfs dfs -cat /ktl1/$MSSV/q3b_count/part-*"
} | tee "$LOG_DIR/c3b_3.log"

{
  echo "\$ hdfs dfs -ls /ktl1/$MSSV/q3b_hour"
  run_u "hdfs dfs -ls /ktl1/$MSSV/q3b_hour"
  echo "\$ hdfs dfs -cat /ktl1/$MSSV/q3b_hour/part-*"
  run_u "hdfs dfs -cat /ktl1/$MSSV/q3b_hour/part-*"
} | tee "$LOG_DIR/c3b_4.log"

{
  echo "\$ hdfs dfs -ls /ktl1/$MSSV/q3b_peak"
  run_u "hdfs dfs -ls /ktl1/$MSSV/q3b_peak"
  echo "\$ hdfs dfs -cat /ktl1/$MSSV/q3b_peak/part-*"
  run_u "hdfs dfs -cat /ktl1/$MSSV/q3b_peak/part-*"
} | tee "$LOG_DIR/c3b_5.log"

run_u "hdfs dfs -get /ktl1/$MSSV/q3b_count /results/ketqua/ && hdfs dfs -get /ktl1/$MSSV/q3b_hour /results/ketqua/ && hdfs dfs -get /ktl1/$MSSV/q3b_peak /results/ketqua/"
echo "=== VM2 (ktl1-pig) FINISHED ==="
