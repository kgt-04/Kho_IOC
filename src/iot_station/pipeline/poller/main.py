"""Poller 24/7: gọi API đối tác theo chu kỳ, ghi DB. Không bao giờ chết vì lỗi tạm thời."""
import logging
import signal
import threading
import time
from concurrent.futures import ThreadPoolExecutor

import config
from api_client import AuthError, NotFound, PartnerApi
from kafka_sink import KafkaSink
import repository

log = logging.getLogger("poller")
stop = threading.Event()


def run_cycle(api: PartnerApi, conn, pool: ThreadPoolExecutor,
              sink: KafkaSink | None = None) -> tuple[int, int, int, list[str]]:
    """Một chu kỳ. Trả (số trạm, dòng đo mới, trạm lỗi, danh sách lỗi).
    Ghi kép: JSON gốc -> Kafka (lỗi chỉ log/đếm), dữ liệu chuẩn hóa -> DB."""
    codes = [s["code"] for s in api.iter_stations()]

    def fetch(code: str):
        try:
            return code, api.get_station(code), None
        except NotFound:
            return code, None, f"{code}: 404"
        except AuthError:
            raise
        except Exception as e:  # lỗi 1 trạm không làm hỏng cả chu kỳ
            return code, None, f"{code}: {e}"

    new_rows, errors = 0, []
    for code, detail, err in pool.map(fetch, codes):
        if err:
            errors.append(err)
            continue
        if sink is not None:
            sink.send(code, detail)  # không bao giờ ném lỗi
        try:
            new_rows += repository.save_station_detail(conn, detail)
        except Exception as e:
            errors.append(f"{code}: lỗi ghi DB {type(e).__name__}: {e}")
    return len(codes), new_rows, len(errors), errors


def main() -> None:
    logging.basicConfig(level=config.LOG_LEVEL, format="%(asctime)s %(levelname)s %(name)s %(message)s")
    config.validate()
    for sig in (signal.SIGTERM, signal.SIGINT):
        signal.signal(sig, lambda *_: stop.set())
    api, conn, sink = PartnerApi(), None, KafkaSink()
    log.info("Poller chạy: %s, chu kỳ %ds, %d luồng, kafka=%s", config.API_BASE_URL, config.POLL_INTERVAL_SEC,
             config.WORKERS, config.KAFKA_TOPIC if sink.enabled else "tắt")
    with ThreadPoolExecutor(config.WORKERS) as pool:
        while not stop.is_set():
            t0, ok, err_text, n, wait_sec = time.monotonic(), True, None, 0, config.POLL_INTERVAL_SEC
            try:
                if conn is None or conn.closed:
                    conn = repository.connect(config.DATABASE_URL)
                n, new_rows, n_err, errors = run_cycle(api, conn, pool, sink)
                if n_err:
                    ok, err_text = False, "; ".join(errors[:5])
                pending = sink.flush()
                log.info("chu kỳ: %d trạm, %d dòng đo mới, %d lỗi | kafka lũy kế: gửi %d, lỗi %d, kẹt %d",
                         n, new_rows, n_err, sink.sent, sink.failed, pending)
            except AuthError as e:
                ok, err_text = False, f"AUTH: {e} (kiểm tra PARTNER_KEY)"
                wait_sec = config.AUTH_BACKOFF_SEC  # key bị từ chối: đừng dội API mỗi 30 giây
                log.error(err_text)
            except Exception as e:
                ok, err_text = False, f"{type(e).__name__}: {e}"
                log.exception("chu kỳ lỗi")
                if conn is not None:
                    try: conn.close()
                    except Exception: pass
                    conn = None  # kết nối lại ở chu kỳ sau
            cycle_ms = int((time.monotonic() - t0) * 1000)
            try:
                if conn is not None:
                    repository.write_heartbeat(conn, ok, err_text, n, cycle_ms)
            except Exception:
                log.exception("không ghi được heartbeat")
            stop.wait(max(1.0, wait_sec - cycle_ms / 1000))
    api.close()
    log.info("Poller dừng")


if __name__ == "__main__":
    main()
