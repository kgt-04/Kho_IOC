# Luồng D: IoT trạm quan trắc. Chỉ ĐỌC; poller chạy liên tục, không dừng. Được source bởi scripts/demo/demo.sh.
FLOW_TITLE="Luồng D - IoT: API trạm -> TimescaleDB (nóng) + Redpanda -> Iceberg -> mart_moi_truong"
STEPS=(d_poller_api d_timescale d_trang_html_canh_bao d_redpanda d_iceberg_raw d_mart d_doi_chieu d_camera)

D_URL=http://127.0.0.1:${IOT_VIEWER_PORT:-8800}
D_TOPIC=iot.stations.raw
D_STATE=/tmp/ioc-demo-d.state   # mốc bản tin Kafka đang theo dõi

d_sql() { docker exec ioc-iot-db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" "$@"' sh "$@"; }
d_mask() { sed -E 's/((api[_-]?key|key|token|password)=)[^& "]+/\1***/Ig'; }

flow_check() {
  need_containers ioc-iot-poller ioc-iot-db ioc-iot-viewer ioc-gateway ioc-redpanda ioc-kafka-connect ioc-trino ioc-airflow || return 1
  curl -fs -m 10 "$D_URL/api/health" >/dev/null && ok "trang IoT $D_URL phản hồi" || fail "trang IoT không phản hồi"
}

d_poller_api() {
  explain "1. Poller gọi API trạm của đối tác qua gateway" "API trạm quan trắc (bên ngoài)" \
    "ioc-iot-poller -> ioc-gateway (poller không ra Internet trực tiếp)" "Log gọi API status 200, chu kỳ khoảng 30s"
  local g p
  g=$(docker logs --since 3m ioc-gateway 2>&1 | grep '/iot-partner/' | tail -4 | d_mask)
  p=$(docker logs --since 3m ioc-iot-poller 2>&1 | grep 'chu kỳ' | tail -3 | d_mask)
  echo "$g"; echo "$p"
  grep -qE '"status":200|status=200' <<<"$g" && [ -n "$p" ] && ok "poller đang gọi API thành công trong 3 phút qua" || fail "không thấy lời gọi 200 trong 3 phút qua"
}

d_timescale() {
  explain "2. Hot path: TimescaleDB" "Kết quả mỗi chu kỳ poller" "Upsert vào ioc-iot-db" "Giá trị mới nhất, trạng thái trạm, heartbeat"
  d_sql -c "select station_code, param_code, value, measured_at at time zone 'Asia/Ho_Chi_Minh' as do_luc_vn from latest_measurements order by 1,2" \
        -c "select station_code, connection_status, last_received_at at time zone 'Asia/Ho_Chi_Minh' as nhan_cuoi_vn from station_status order by observed_at desc limit 1" \
        -c "select extract(epoch from now()-last_success_at)::int as giay_tu_lan_lay_ok, cycles_ok, cycles_failed from poller_heartbeat" || return 1
  local hb age
  hb=$(d_sql -At -c "select extract(epoch from now()-last_success_at)::int from poller_heartbeat")
  age=$(d_sql -At -c "select extract(epoch from now()-max(measured_at))::int/3600 from latest_measurements")
  [ -n "$age" ] || { fail "latest_measurements rỗng"; return 1; }
  [ "$age" -ge 1 ] && note "LƯU Ý: số đo mới nhất đã cũ ${age} giờ (trạm không gửi số đo mới); poller vẫn chạy."
  [ "${hb:-999}" -le 120 ] && ok "poller lấy thành công cách đây ${hb}s" || fail "heartbeat quá 120s (${hb}s)"
}

d_trang_html_canh_bao() {
  explain "3. Trang HTML và cảnh báo" "TimescaleDB" "FastAPI viewer (đọc DB nóng), luật cảnh báo chạy bằng Airflow" \
    "$D_URL và $D_URL/api/alerts"
  local code
  code=$(curl -s -m 10 -o /dev/null -w '%{http_code}' "$D_URL/")
  echo "  GET $D_URL/ -> HTTP $code"
  curl -fsS -m 15 "$D_URL/api/alerts" | python3 -c '
import json,sys
d=json.load(sys.stdin); print("  cảnh báo đang bật:", d["counts"])
for a in d["firing"]: print("  - [%s] %s | %s | từ %s" % (a["severity"], a["title"], a["station_name"], a["firing_since"][:19]))' || { fail "/api/alerts lỗi"; return 1; }
  [ "$code" = 200 ] && ok "mở trình duyệt: $D_URL" || fail "trang chủ trả $code"
}

d_hw() { docker exec ioc-redpanda rpk topic describe "$D_TOPIC" -p | awk 'NR>1{s+=$NF} END{print s+0}'; }

d_redpanda() {
  explain "4. Song song: bản tin lên bus" "JSON gốc mỗi lần poller lấy trạm" "Poller -> Redpanda topic $D_TOPIC" \
    "High-watermark tăng, xem bản tin mới nhất"
  local h0 h1 p off msg end
  h0=$(d_hw); end=$(($(date +%s) + 100))
  note "high-watermark hiện tại: $h0, chờ chu kỳ poller kế tiếp..."
  until h1=$(d_hw); [ "$h1" -gt "$h0" ]; do
    [ "$(date +%s)" -gt "$end" ] && { fail "100s không có bản tin mới"; return 1; }
    sleep 3
  done
  read -r p off <<<"$(docker exec ioc-redpanda rpk topic describe "$D_TOPIC" -p | awk 'NR>1 && $NF>m {m=$NF; p=$1} END{print p, m-1}')"
  msg=$(timeout 20 docker exec ioc-redpanda rpk topic consume "$D_TOPIC" -p "$p" -o "$off" -n 1 -f '%v\n') || { fail "không đọc được bản tin"; return 1; }
  python3 -c '
import json,sys
d=json.loads(sys.argv[1]); v=d.get("payload") if "station_code" not in d else d
v=json.loads(v) if isinstance(v,str) and "station_code" not in d else v
body=v["payload"]; body=json.loads(body) if isinstance(body,str) else body
print("  trạm=%s lấy lúc=%s trạng thái=%s" % (v["station_code"], v["fetched_at"], body["station"]["connection_status"]))
for x in body["parameters"][:7]: print("   ", x["code"], x.get("value"), x.get("unit"), "đo lúc", x.get("measured_at"))
open(sys.argv[2],"w").write("D_FETCHED=%s\nD_T0=%s\n" % (v["fetched_at"], sys.argv[3]))' "$msg" "$D_STATE" "$(date +%s)" || { fail "bản tin sai định dạng"; return 1; }
  ok "high-watermark $h0 -> $h1 (partition $p, offset $off)"
}

d_iceberg_raw() {
  explain "5. Lưu lâu dài: Iceberg" "Topic $D_TOPIC" "Iceberg Kafka Connect sink (commit khoảng 10-60s)" "iceberg.raw.iot__stations_raw"
  [ -f "$D_STATE" ] || { fail "chạy bước 4 trước"; return 1; }
  . "$D_STATE"
  local n end=$(($(date +%s) + 150)) w="where fetched_at = '$D_FETCHED'"
  until n=$(tq "select count(*) from iceberg.raw.iot__stations_raw $w"); [ "${n:-0}" -ge 1 ]; do
    [ "$(date +%s)" -gt "$end" ] && { fail "150s chưa thấy bản tin $D_FETCHED trong Iceberg"; return 1; }
    sleep 3
  done
  note "bản tin thấy trong Iceberg sau tối đa $(($(date +%s) - D_T0))s kể từ khi đọc trên bus"
  tshow "select station_code, fetched_at, _kafka_partition, _kafka_offset, length(payload) as do_dai_json from iceberg.raw.iot__stations_raw $w"
  ok "tổng bản tin trong raw: $(tq 'select count(*) from iceberg.raw.iot__stations_raw')"
}

d_mart() {
  explain "6. Biến đổi thành mart môi trường" "iceberg.raw.iot__stations_raw" \
    "dbt: stg_iot_measurements -> fct_iot_measurements -> mart_moi_truong" "Giá trị mới nhất và tổng hợp theo giờ"
  dbtx run -s +mart_moi_truong__gia_tri_moi_nhat +mart_moi_truong__theo_gio | tail -12 || { fail "dbt run lỗi"; return 1; }
  tshow "select ten_tram, ma_chi_so, gia_tri, don_vi, thoi_diem_do_vn, so_phut_tu_lan_do from iceberg.mart_moi_truong.gia_tri_moi_nhat order by 1,2"
  local n; n=$(tq "select count(*) from iceberg.mart_moi_truong.gia_tri_moi_nhat")
  [ "${n:-0}" -ge 1 ] && ok "mart có $n chỉ số" || fail "mart rỗng"
}

d_doi_chieu() {
  explain "7. Đối chiếu số liệu" "TimescaleDB, Kafka, Iceberg" \
    "iot-recon-timescale-kafka-iceberg.py + so từng giá trị mới nhất DB nóng với mart" "Hai phép [OK], giá trị khớp"
  local a b
  python3 scripts/tests/iot-recon-timescale-kafka-iceberg.py || { fail "script đối chiếu không đạt"; return 1; }
  a=$(d_sql -At -F'|' -c "select station_code, param_code, round(value::numeric,3), to_char(measured_at at time zone 'UTC','YYYY-MM-DD HH24:MI:SS') from latest_measurements" | LC_ALL=C sort)
  b=$(tq "select ma_tram, ma_chi_so, cast(cast(gia_tri as decimal(18,3)) as varchar), date_format(thoi_diem_do_vn - interval '7' hour, '%Y-%m-%d %H:%i:%s') from iceberg.mart_moi_truong.gia_tri_moi_nhat" | tr '\t' '|' | LC_ALL=C sort)
  paste -d' ' <(sed 's/^/  db_nóng: /' <<<"$a") <(sed 's/^/ mart: /' <<<"$b")
  [ -n "$a" ] && [ "$a" = "$b" ] && ok "$(wc -l <<<"$a") giá trị mới nhất khớp tuyệt đối (giờ UTC, 3 chữ số thập phân)" || fail "giá trị DB nóng và mart lệch"
}

d_camera() {
  explain "8. Camera trên cùng trang IoT" "Camera RTSP tại hiện trường" "MediaMTX chuyển sang HLS, xem trong trình duyệt" \
    "$D_URL (mục 'Camera trực tiếp')"
  curl -fsS -m 15 "$D_URL/api/cameras" | python3 -c '
import json,sys,collections
d=json.load(sys.stdin); c=d["cameras"]
print("  MediaMTX:", "OK" if d["mediamtx_ok"] else "LỖI", "| số camera:", len(c), "| trạng thái:", dict(collections.Counter(x["status"] for x in c)))
sys.exit(0 if d["mediamtx_ok"] and c else 1)' || { fail "API camera / MediaMTX lỗi"; return 1; }
  echo "  Mở: $D_URL  -> kéo xuống 'Camera trực tiếp', chọn 1 camera."
  note "Camera CHỈ lên hình khi máy demo ở mạng được phép (ví dụ 4G). 'idle' = chưa ai xem, CHƯA chứng minh camera lên được."
  ok "trang và danh sách camera sẵn sàng (bước này KHÔNG kiểm tra hình thực tế)"
}
