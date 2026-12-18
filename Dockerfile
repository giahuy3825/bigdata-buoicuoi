FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8
ENV PYTHONIOENCODING=utf-8

RUN apt-get update && apt-get install -y --no-install-recommends \
    openjdk-8-jdk \
    openssh-server \
    openssh-client \
    curl \
    wget \
    python3 \
    python3-pip \
    python3-numpy \
    procps \
    sudo \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN ln -sf /usr/lib/jvm/java-8-openjdk-amd64/bin/jps /usr/local/bin/jps

RUN useradd -m -s /bin/bash hadoopuser \
    && echo "hadoopuser:hadoopuser" | chpasswd \
    && usermod -aG sudo hadoopuser \
    && echo "hadoopuser ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/hadoopuser \
    && chmod 0440 /etc/sudoers.d/hadoopuser

# Install Apache Hadoop 3.3.6 from fast CDN mirror
RUN curl -fSL https://dlcdn.apache.org/hadoop/common/hadoop-3.3.6/hadoop-3.3.6.tar.gz -o /tmp/hadoop-3.3.6.tar.gz \
    && tar -xzf /tmp/hadoop-3.3.6.tar.gz -C /usr/local/ \
    && mv /usr/local/hadoop-3.3.6 /usr/local/hadoop \
    && rm -f /tmp/hadoop-3.3.6.tar.gz \
    && mkdir -p /usr/local/hadoop/data/nameNode /usr/local/hadoop/data/dataNode /usr/local/hadoop/logs

# Copy Spark 3.5.3 directly from official Docker image
COPY --from=apache/spark:3.5.3 /opt/spark /home/hadoopuser/spark

# Install Apache Pig 0.17.0
RUN curl -fSL --retry 3 https://archive.apache.org/dist/pig/pig-0.17.0/pig-0.17.0.tar.gz -o /tmp/pig-0.17.0.tar.gz \
    && tar -xzf /tmp/pig-0.17.0.tar.gz -C /home/hadoopuser/ \
    && mv /home/hadoopuser/pig-0.17.0 /home/hadoopuser/pig \
    && rm -f /tmp/pig-0.17.0.tar.gz

# Copy Hadoop 1-node pseudo-distributed configs
COPY conf/core-site.xml /usr/local/hadoop/etc/hadoop/core-site.xml
COPY conf/hdfs-site.xml /usr/local/hadoop/etc/hadoop/hdfs-site.xml
COPY conf/yarn-site.xml /usr/local/hadoop/etc/hadoop/yarn-site.xml
COPY conf/mapred-site.xml /usr/local/hadoop/etc/hadoop/mapred-site.xml
RUN printf "localhost\n" > /usr/local/hadoop/etc/hadoop/workers

RUN echo 'export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64' >> /usr/local/hadoop/etc/hadoop/hadoop-env.sh

# Speed up Spark on YARN by pointing spark.yarn.jars to HDFS
RUN mkdir -p /home/hadoopuser/spark/conf \
    && printf "spark.yarn.jars hdfs://localhost:9000/spark-jars/*.jar\n" > /home/hadoopuser/spark/conf/spark-defaults.conf

# Environment variables
RUN printf 'export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64\nexport HADOOP_HOME=/usr/local/hadoop\nexport HADOOP_COMMON_HOME=$HADOOP_HOME\nexport HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop\nexport HADOOP_HDFS_HOME=$HADOOP_HOME\nexport HADOOP_MAPRED_HOME=$HADOOP_HOME\nexport HADOOP_YARN_HOME=$HADOOP_HOME\nexport SPARK_HOME=/home/hadoopuser/spark\nexport PIG_HOME=/home/hadoopuser/pig\nexport PIG_CLASSPATH=$HADOOP_CONF_DIR\nexport PYSPARK_PYTHON=python3\nexport PDSH_RCMD_TYPE=ssh\nexport PATH=$PATH:$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$SPARK_HOME/bin:$PIG_HOME/bin\n' > /etc/profile.d/ktl1.sh \
    && cat /etc/profile.d/ktl1.sh >> /home/hadoopuser/.bashrc

# Passwordless SSH to localhost
RUN mkdir -p /var/run/sshd /home/hadoopuser/.ssh \
    && ssh-keygen -t rsa -P "" -f /home/hadoopuser/.ssh/id_rsa \
    && cat /home/hadoopuser/.ssh/id_rsa.pub >> /home/hadoopuser/.ssh/authorized_keys \
    && printf "Host *\n  StrictHostKeyChecking no\n  UserKnownHostsFile=/dev/null\n  LogLevel ERROR\n" > /home/hadoopuser/.ssh/config \
    && chmod 700 /home/hadoopuser/.ssh \
    && chmod 600 /home/hadoopuser/.ssh/authorized_keys /home/hadoopuser/.ssh/config /home/hadoopuser/.ssh/id_rsa

# Copy ~/ktl1 data and scripts
COPY ktl1_data/ /home/hadoopuser/ktl1/
COPY q3a_wordcount.py /home/hadoopuser/ktl1/q3a_wordcount.py
COPY q3b.pig /home/hadoopuser/ktl1/q3b.pig

RUN chown -R hadoopuser:hadoopuser /usr/local/hadoop /home/hadoopuser

COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 22 9870 8088 19888 9000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
