# Luồng C: CDC đọc thẳng DB bản dựng tại máy ioc_laocai (chỉ ghi dòng demo tiền tố demo_cdc_). Được source bởi scripts/demo/demo.sh.
FLOW_TITLE="Luồng C - CDC: nhập liệu ở DB nguồn ioc_laocai -> Debezium -> Redpanda -> Iceberg -> dbt merge"
STEPS=(c_kiem_tra_connector c_nhap_lieu c_su_kien_redpanda c_changelog_iceberg c_dbt_merge c_doi_chieu)

C_CONNECT=http://localhost:${CONNECT_PORT:-8083}
C_STATE=/tmp/ioc-demo-c.state        # id dòng demo + mốc commit, để chạy được từng bước
C_TAG=demo_cdc                       # tiền tố code của biểu demo: chỉ reset những dòng này
C_VARS='{cdc_enabled: true}'
C_LOG=iceberg.raw.cdc_ioc_public__report_cell
C_STATE_TBL=iceberg.raw.cdc_state_ioc_public__report_cell
C_TOPIC=raw.cdc_ioc_public__report_cell

c_psql() { docker exec -i ioc-laocai-pg18 psql -U ioc_cdc_demo -d ioc_laocai -v ON_ERROR_STOP=1 -q "$@"; }   # role chỉ dùng cho demo
c_load() { [ -f "$C_STATE" ] || { fail "chưa có dữ liệu demo, chạy bước 2 (c_nhap_lieu) trước"; return 1; }; . "$C_STATE"; }
c_ids() { echo "'$C_UPD','$C_DEL','$C_NEW'"; }

c_connectors_ok() {
  local c s rc=0
  for c in cdc-ioc-source iceberg-sink-raw-cdc-ioc; do
    s=$(curl -fsS -m 10 "$C_CONNECT/connectors/$c/status" | python3 -c \
      'import json,sys; s=json.load(sys.stdin); print(s["connector"]["state"], *[t["state"] for t in s["tasks"]])')
    if [ -n "$s" ] && ! grep -qvw RUNNING <<<"${s// /$'\n'}"; then ok "$c: $s"; else fail "$c: ${s:-không phản hồi}"; rc=1; fi
  done
  return $rc
}
flow_check() { need_containers ioc-laocai-pg18 ioc-redpanda ioc-kafka-connect ioc-trino ioc-airflow && c_connectors_ok; }

flow_reset() {  # xóa đúng các biểu demo (cascade sheet/row/cell), chờ sự kiện delete vào Iceberg rồi merge lại cdc_state
  local cells n want end
  cells=$(c_psql -At -c "select coalesce(string_agg(quote_literal(c.id::text), ','), '') from report_cell c
    join report_row r on r.id = c.row_id join report_sheet s on s.id = r.sheet_id join report_form f on f.id = s.form_id
    where f.code like '${C_TAG}\_%'") || return 1
  c_psql -At -c "with x as (delete from report_form where code like '${C_TAG}\_%' returning 1) select 'đã xóa biểu demo: ' || count(*) from x" || return 1
  if [ -n "$cells" ]; then
    want=$(tr ',' '\n' <<<"$cells" | wc -l); end=$(($(date +%s) + 180))
    until n=$(tq "select count(distinct id) from $C_LOG where _op='d' and cast(id as varchar) in ($cells)"); [ "${n:-0}" -ge "$want" ]; do
      [ "$(date +%s)" -gt "$end" ] && { fail "hết 180s chưa thấy sự kiện delete trong changelog"; return 1; }
      sleep 3
    done
    dbtx run -s tag:cdc --vars "$C_VARS" | tail -3 || return 1
    n=$(tq "select count(*) from $C_STATE_TBL where cast(id as varchar) in ($cells)")
    [ "$n" = 0 ] || { fail "cdc_state còn $n ô demo"; return 1; }
  fi
  rm -f "$C_STATE"
  [ "$(c_psql -At -c "select count(*) from report_form where code like '${C_TAG}\_%'")" = 0 ] || { fail "nguồn còn biểu demo"; return 1; }
  ok "đã hoàn tác; nguồn và cdc_state không còn dòng demo (changelog append-only vẫn giữ lịch sử)"
}

c_kiem_tra_connector() {
  explain "1. Kiểm tra đường ống CDC" "Postgres ioc_laocai (publication + replication slot dbz_ioc_cdc)" \
    "Debezium source + Iceberg sink trên Kafka Connect" "Hai connector RUNNING, slot đang active"
  c_connectors_ok || return 1
  c_psql -c "select slot_name, active, pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), confirmed_flush_lsn)) as wal_cho from pg_replication_slots"
  [ "$(c_psql -At -c "select count(*) from pg_replication_slots where slot_name='dbz_ioc_cdc' and active")" = 1 ] || fail "slot CDC không active"
}

c_nhap_lieu() {
  explain "2. Người dùng nhập liệu (insert / update / delete)" "1 biểu demo mới (code demo_cdc_*) trong ioc_laocai" \
    "psql: INSERT biểu + 2 ô, rồi UPDATE 1 ô, DELETE 1 ô, INSERT thêm 1 ô" "Giao dịch đã commit ở nguồn"
  c_psql -c "delete from report_form where code like '${C_TAG}\_%'" || return 1   # dọn dòng demo lần trước
  local f s r tag val
  tag=$(date +%s); val=$((tag % 100000)).5
  read -r f s r C_UPD C_DEL C_NEW <<<"$(python3 -c 'import uuid; print(*[uuid.uuid4() for _ in range(6)])')"
  c_psql --single-transaction <<SQL || { fail "ghi nguồn lỗi"; return 1; }
insert into report_form (id, code, display_code, name, dept_code, dept_name, group_code, group_name, period_type,
  base_period, is_free, sort_order, created_at_utc, updated_at_utc)
values ('$f', '${C_TAG}_$tag', '${C_TAG}_$tag', 'Biểu demo CDC', 'DEMO', 'Phòng demo', 'DEMO', 'Nhóm demo', 'NAM', '2026',
  false, 9997, now() at time zone 'utc', now() at time zone 'utc');
insert into report_sheet (id, form_id, period, current_version, status, source, row_version, created_at_utc, updated_at_utc)
values ('$s', '$f', '2026', 1, 'draft', '$C_TAG', 1, now() at time zone 'utc', now() at time zone 'utc');
insert into report_row (id, sheet_id, version, ordinal, kind, level) values ('$r', '$s', 1, 1, 'data', 0);
insert into report_cell (id, row_id, col_key, num_value, text_value) values
  ('$C_UPD', '$r', 'c_sua', 100, 'giá trị cũ'), ('$C_DEL', '$r', 'c_xoa', 200, 'sẽ bị xóa');
SQL
  c_psql --single-transaction <<SQL || { fail "update/delete lỗi"; return 1; }
update report_cell set num_value = $val, text_value = 'đã sửa $tag' where id = '$C_UPD';
delete from report_cell where id = '$C_DEL';
insert into report_cell (id, row_id, col_key, num_value, text_value) values ('$C_NEW', '$r', 'c_moi', 300, 'ô mới');
SQL
  local ms; ms=$(date +%s%3N)
  printf 'C_FORM=%s\nC_UPD=%s\nC_DEL=%s\nC_NEW=%s\nC_VAL=%s\nC_MS=%s\n' "$f" "$C_UPD" "$C_DEL" "$C_NEW" "$val" "$ms" >"$C_STATE"
  c_psql -c "select col_key, num_value, text_value from report_cell where row_id='$r' order by col_key"
  ok "đã commit biểu ${C_TAG}_$tag; ô c_sua = $val, ô c_xoa đã xóa, ô c_moi mới thêm"
}

c_su_kien_redpanda() {
  explain "3. Sự kiện thay đổi trên bus" "WAL của Postgres ioc_laocai" "Debezium -> Redpanda topic $C_TOPIC (rpk)" \
    "Các sự kiện c / u / d của đúng các ô vừa nhập"
  c_load || return 1
  local i out
  for i in $(seq 1 30); do
    # đọc 200 bản tin cuối rồi TỰ thoát (-n): không phụ thuộc timeout + đường ống docker.exe (WSL nuốt đầu ra khi bị kill)
    out=$(timeout 60 docker exec ioc-redpanda rpk topic consume "$C_TOPIC" -o -200 -n 200 -f '%o\t%v\n' 2>/dev/null \
      | grep -E "$C_UPD|$C_DEL|$C_NEW" | python3 -c '
import json,sys
for line in sys.stdin:
    off, v = line.split("\t", 1)
    if not v.strip(): continue
    d = json.loads(v); p = d.get("payload", d)
    print("  offset=%s op=%s id=%s col=%s text=%s" % (off, p.get("_op") or p.get("__op") or p.get("op"), p.get("id","")[:8], p.get("col_key"), p.get("text_value")))')
    [ "$(grep -c offset= <<<"$out")" -ge 5 ] && break
    sleep 2
  done
  echo "$out"
  [ "$(grep -c offset= <<<"$out")" -ge 5 ] || fail "chưa đủ 5 sự kiện (2 insert, 1 update, 1 delete, 1 insert) trên topic"
}

c_changelog_iceberg() {
  explain "4. Changelog trong lakehouse" "Topic raw.cdc_ioc_*" "Iceberg Kafka Connect sink (commit theo chu kỳ)" \
    "$C_LOG: mỗi sự kiện 1 dòng, append-only"
  c_load || return 1
  local n=0 end=$(($(date +%s) + 180)) w="where cast(id as varchar) in ($(c_ids))"
  until n=$(tq "select count(*) from $C_LOG $w"); [ "${n:-0}" -ge 5 ]; do
    [ "$(date +%s)" -gt "$end" ] && { fail "hết 180s, changelog mới có ${n:-0}/5 sự kiện"; return 1; }
    sleep 3
  done
  note "độ trễ commit nguồn -> thấy trong Iceberg: tối đa $((($(date +%s%3N) - C_MS) / 1000))s (tính cả thời gian chờ giữa các bước)"
  tshow "select _op, col_key, num_value, text_value, _lsn, from_unixtime(_source_ts_ms/1000.0) as commit_nguon
         from $C_LOG $w order by _lsn, _kafka_offset"
  ok "đủ $n sự kiện trong changelog"
}

c_dbt_merge() {
  explain "5. Dựng trạng thái hiện tại" "Changelog iceberg.raw.cdc_ioc_*" \
    "dbt run -s tag:cdc (incremental merge, bật bằng biến cdc_enabled)" "iceberg.raw.cdc_state_ioc_*: giá trị mới, dòng xóa biến mất"
  c_load || return 1
  local t0 got new del; t0=$(date +%s)
  dbtx run -s tag:cdc --vars "$C_VARS" | tail -14 || { fail "dbt run lỗi"; return 1; }
  note "dbt merge mất $(($(date +%s) - t0))s; từ commit nguồn tới bảng hiện tại: $((($(date +%s%3N) - C_MS) / 1000))s (gồm chờ giữa các bước)"
  tshow "select col_key, num_value, text_value, _op, _loaded_at from $C_STATE_TBL
         where cast(id as varchar) in ($(c_ids)) order by col_key"
  got=$(tq "select count(*) from $C_STATE_TBL where cast(id as varchar)='$C_UPD' and num_value = decimal '$C_VAL'")
  new=$(tq "select count(*) from $C_STATE_TBL where cast(id as varchar)='$C_NEW'")
  del=$(tq "select count(*) from $C_STATE_TBL where cast(id as varchar)='$C_DEL'")
  note "Lưu ý: hiện CHƯA có mart nào đọc cdc_state (CDC đang tắt mặc định); luồng dừng ở bảng trạng thái hiện tại."
  [ "$got" = 1 ] && [ "$new" = 1 ] && [ "$del" = 0 ] && ok "ô sửa = $C_VAL, ô mới có mặt, ô xóa không còn" \
    || fail "trạng thái sai: sửa=$got mới=$new còn-ô-xóa=$del"
}

c_doi_chieu() {
  explain "6. Đối chiếu nguồn <-> lakehouse" "4 bảng ioc_laocai và 4 bảng cdc_state_ioc" \
    "dbt run-operation cdc_recon_all (đếm + checksum qua Trino), so riêng các ô demo" "4 dòng RECON OK"
  c_load || return 1
  local a b out
  a=$(c_psql -At -F'|' -c "select id, col_key, num_value, text_value from report_cell where id in ($(c_ids)) order by col_key")
  b=$(tq "select cast(id as varchar), col_key, cast(num_value as varchar), text_value from $C_STATE_TBL
          where cast(id as varchar) in ($(c_ids)) order by col_key" | tr '\t' '|')
  echo "  nguồn ioc_laocai:"; sed 's/^/    /' <<<"$a"; echo "  cdc_state:"; sed 's/^/    /' <<<"$b"
  [ -n "$a" ] && [ "$a" = "$b" ] || { fail "ô demo lệch giữa nguồn và cdc_state"; return 1; }
  out=$(dbtx run-operation cdc_recon_all | grep RECON | sed 's/.*RECON /  RECON /')
  echo "$out"
  [ "$(grep -c "'OK'" <<<"$out")" = 4 ] && ok "ô demo khớp; đối chiếu 4/4 bảng OK" || fail "đối chiếu toàn bảng không đủ 4/4 OK"
}
