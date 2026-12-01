"""Ghi kép (dual write) JSON gốc mỗi lần lấy chi tiết trạm vào Redpanda/Kafka (pha 10a lakehouse IOC).

Topic mặc định `iot.stations.raw`, khóa = mã trạm. Giá trị là phong bì JSON cố định để Iceberg sink
tạo bảng ổn định: {station_code, fetched_at, source, payload (chuỗi JSON gốc)}.
Lỗi Kafka KHÔNG được làm dừng ghi DB: mọi lỗi chỉ được log + đếm.
"""
import json
import logging
import threading
from datetime import datetime, timezone

import config

log = logging.getLogger("poller.kafka")


class KafkaSink:
    def __init__(self) -> None:
        self.enabled = bool(config.KAFKA_BOOTSTRAP)
        self.sent = self.failed = 0  # đếm lũy kế từ lúc poller khởi động
        self._lock = threading.Lock()
        self._producer = None
        if not self.enabled:
            log.info("KAFKA_BOOTSTRAP rỗng -> tắt ghi Kafka")
            return
        try:
            from confluent_kafka import Producer
            self._producer = Producer({
                "bootstrap.servers": config.KAFKA_BOOTSTRAP,
                "client.id": "iot-station-poller",
                "acks": "all",
                "enable.idempotence": True,
                "compression.type": "lz4",
                "linger.ms": 100,
                "message.timeout.ms": 30000,      # quá hạn -> callback báo lỗi, không chặn vòng lặp
                "queue.buffering.max.messages": 100000,
            })
        except Exception as e:  # thiếu thư viện / cấu hình sai: vẫn chạy DB như cũ
            self.enabled = False
            log.error("Không khởi tạo được Kafka producer (%s) -> tắt ghi Kafka", e)

    def _on_delivery(self, err, msg) -> None:
        with self._lock:
            if err is None:
                self.sent += 1
            else:
                self.failed += 1
                log.warning("Kafka giao lỗi key=%s: %s", msg.key(), err)

    def send(self, station_code: str, detail: dict) -> None:
        if not self.enabled:
            return
        envelope = {
            "station_code": station_code,
            "fetched_at": datetime.now(timezone.utc).isoformat(timespec="milliseconds"),
            "source": "partner-api",
            "payload": json.dumps(detail, ensure_ascii=False),
        }
        try:
            self._producer.produce(config.KAFKA_TOPIC, key=station_code.encode(),
                                   value=json.dumps(envelope, ensure_ascii=False).encode(),
                                   on_delivery=self._on_delivery)
            self._producer.poll(0)
        except Exception as e:  # BufferError (hàng đợi đầy), KafkaException...
            with self._lock:
                self.failed += 1
            log.warning("Kafka produce lỗi key=%s: %s", station_code, e)

    def flush(self, timeout: float = 5.0) -> int:
        """Đẩy hết hàng đợi cuối chu kỳ. Trả số bản tin còn kẹt (Redpanda không tới được)."""
        if not self.enabled:
            return 0
        try:
            return self._producer.flush(timeout)
        except Exception as e:
            log.warning("Kafka flush lỗi: %s", e)
            return -1
