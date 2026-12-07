#!/usr/bin/env bash
# Bộ giả lập cán bộ thao tác trên DB nguồn ioc_laocai để CDC có dữ liệu "sống".
# Chỉ ghi vào 4 bảng đang CDC (report_form không đổi; report_sheet/row/cell) bằng role ioc_cdc_demo.
# Mọi bản ghi giả lập có report_sheet.source = 'gia_lap_cdc'; sửa/xóa CHỈ trên chính các sheet này, không đụng dữ liệu thật.
# Trạng thái chỉ dùng giá trị hợp lệ của kho: nhap, cho_duyet, da_duyet, tra_lai.
#
#   scripts/tools/gia-lap-cdc.sh once            # chạy 1 thao tác
#   scripts/tools/gia-lap-cdc.sh run [giây] [số] # lặp (mặc định 8 giây giờ hành chính, 60 giây ngoài giờ; số = số thao tác tối đa)
#   scripts/tools/gia-lap-cdc.sh status          # đếm dữ liệu giả lập
#   scripts/tools/gia-lap-cdc.sh clean           # xóa mọi sheet giả lập (cascade row/cell; CDC ghi sự kiện delete)
# Dừng khi đang chạy: Ctrl+C. KHÔNG chạy trong lúc pipeline đêm (02:00-04:30 VN); script tự nghỉ trong khung này.
set -euo pipefail
TAG=gia_lap_cdc
psqlx() { docker exec -i ioc-laocai-pg18 psql -U ioc_cdc_demo -d ioc_laocai -v ON_ERROR_STOP=1 -At "$@"; }

tick() {
  psqlx <<SQL 2>&1 | sed -n 's/^NOTICE:  //p'
do \$\$
declare r double precision := random(); f uuid; s uuid; w uuid; c uuid; per text; st text;
begin
  select id into s from report_sheet where source = '$TAG' order by random() limit 1;
  if s is null or r < 0.25 then   -- tạo biểu nhập mới trên một biểu thật còn trống kỳ hôm nay
    per := 'D' || to_char(now() at time zone 'Asia/Ho_Chi_Minh', 'YYYY-MM-DD');
    select id into f from report_form fo where not exists (select 1 from report_sheet x where x.form_id = fo.id and x.period = per) order by random() limit 1;
    if f is null then raise notice 'bỏ qua: mọi biểu đã có kỳ %', per; return; end if;
    s := gen_random_uuid(); w := gen_random_uuid();
    insert into report_sheet (id, form_id, period, current_version, status, changed_by, source, row_version, created_at_utc, updated_at_utc, changed_at_utc)
      values (s, f, per, 1, 'nhap', 'gia_lap', '$TAG', 1, now() at time zone 'utc', now() at time zone 'utc', now() at time zone 'utc');
    insert into report_row (id, sheet_id, version, ordinal, kind, level) values (w, s, 1, 1, 'chi_tiet', 0);
    insert into report_cell (id, row_id, col_key, num_value, text_value) values
      (gen_random_uuid(), w, 'stt', 1, null), (gen_random_uuid(), w, 'noi_dung', null, 'Giả lập ' || to_char(now(), 'HH24:MI:SS')),
      (gen_random_uuid(), w, 'so_lieu', round((random() * 1000)::numeric, 1), null);
    raise notice 'TẠO sheet % (form %, kỳ %)', s, f, per;
  elsif r < 0.80 then             -- sửa một ô số liệu
    select c2.id, c2.row_id into c, w from report_cell c2 join report_row ro on ro.id = c2.row_id
      where ro.sheet_id = s and c2.col_key = 'so_lieu' order by random() limit 1;
    if c is null then
      insert into report_cell (id, row_id, col_key, num_value) select gen_random_uuid(), id, 'so_lieu', round((random() * 1000)::numeric, 1)
        from report_row where sheet_id = s order by random() limit 1;
      raise notice 'THÊM ô vào sheet %', s;
    else
      update report_cell set num_value = round((random() * 1000)::numeric, 1) where id = c;
      update report_sheet set row_version = row_version + 1, updated_at_utc = now() at time zone 'utc', changed_at_utc = now() at time zone 'utc' where id = s;
      raise notice 'SỬA ô % của sheet %', c, s;
    end if;
  elsif r < 0.95 then             -- chuyển trạng thái theo vòng đời hợp lệ
    select status into st from report_sheet where id = s;
    st := case st when 'nhap' then 'cho_duyet' when 'cho_duyet' then (case when random() < 0.8 then 'da_duyet' else 'tra_lai' end) when 'tra_lai' then 'nhap' else 'da_duyet' end;
    update report_sheet set status = st, row_version = row_version + 1, updated_at_utc = now() at time zone 'utc', changed_at_utc = now() at time zone 'utc' where id = s;
    raise notice 'ĐỔI trạng thái sheet % -> %', s, st;
  else                            -- xóa một ô
    delete from report_cell where id = (select c2.id from report_cell c2 join report_row ro on ro.id = c2.row_id
      where ro.sheet_id = s and c2.col_key = 'so_lieu' limit 1) returning id into c;
    raise notice 'XÓA ô % của sheet %', coalesce(c::text, '(không có)'), s;
  end if;
end \$\$;
SQL
}

in_batch_window() { local h; h=$(TZ=Asia/Ho_Chi_Minh date +%H); [ "$h" -ge 2 ] && [ "$h" -lt 5 ]; }
business_hours() { local h; h=$(TZ=Asia/Ho_Chi_Minh date +%H); [ "$h" -ge 8 ] && [ "$h" -lt 17 ]; }

case "${1:-}" in
  once) tick ;;
  run)
    every=${2:-}; max=${3:-0}; n=0
    while [ "$max" = 0 ] || [ "$n" -lt "$max" ]; do
      if in_batch_window; then echo "$(date +%T) nghỉ: đang khung pipeline đêm (02:00-05:00 VN)"; sleep 300; continue; fi
      echo "$(date +%T) $(tick)"; n=$((n + 1))
      if [ -n "$every" ]; then sleep "$every"; elif business_hours; then sleep $((5 + RANDOM % 6)); else sleep 60; fi
    done ;;
  status) psqlx -c "select count(*) as sheet, (select count(*) from report_row r join report_sheet s on s.id=r.sheet_id where s.source='$TAG') as dong,
    (select count(*) from report_cell c join report_row r on r.id=c.row_id join report_sheet s on s.id=r.sheet_id where s.source='$TAG') as o,
    coalesce(string_agg(distinct status, ','), '-') as trang_thai from report_sheet where source = '$TAG'" ;;
  clean) psqlx -c "with x as (delete from report_sheet where source = '$TAG' returning 1) select 'đã xóa ' || count(*) || ' sheet giả lập' from x" ;;
  *) sed -n '2,12p' "$0"; exit 1 ;;
esac
