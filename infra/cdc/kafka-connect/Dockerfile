# Kafka Connect cho CDC (pha 09): Debezium Postgres source (có sẵn trong image Debezium)
# + Apache Iceberg Kafka Connect sink (gom jar từ Maven Central theo iceberg-sink-plugin-pom.xml).
# Ghim: debezium/connect 3.7.1.Final (Maven 2026-11-06), Iceberg 1.12.0 (2026-09-25), Maven 3.9.12.

FROM maven:3.9.12-eclipse-temurin-21 AS iceberg-plugin
WORKDIR /w
COPY iceberg-sink-plugin-pom.xml pom.xml
# Thử lại khi mạng chập chờn (Maven Central thỉnh thoảng timeout); cache ~/.m2 giữa các lần tạo image
RUN --mount=type=cache,target=/root/.m2 \
    for i in 1 2 3; do \
      mvn -B -q -Dmaven.wagon.http.retryHandler.count=3 \
          org.apache.maven.plugins:maven-dependency-plugin:3.8.1:copy-dependencies \
          -DincludeScope=runtime -DoutputDirectory=/plugins/iceberg-sink && break; \
      sleep 5; \
    done \
    && test "$(ls /plugins/iceberg-sink | wc -l)" -gt 20

FROM quay.io/debezium/connect:3.7.1.Final
COPY --from=iceberg-plugin /plugins/iceberg-sink /kafka/connect/iceberg-sink
