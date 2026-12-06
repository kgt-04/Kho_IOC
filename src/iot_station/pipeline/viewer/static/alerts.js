// Cảnh báo IoT trên trang: banner + chỉ báo đầu trang, danh sách đang bật, lịch sử, vòng đánh dấu trạm trên bản đồ.
// Nguồn: /api/alerts (bảng alert_events/alert_state do DAG Airflow iot_alerts ghi, UTC). Làm mới mỗi 30 giây.
// Dùng chung phạm vi toàn cục với app.js (map, $, esc, vnTime, fmtVal, cssVar, getJson).
const ALERT_REFRESH_MS = 30000;
const SEV_LABEL = {critical: "Nghiêm trọng", warning: "Cảnh báo"};
const alertHalos = {};

const alertTarget = (a) => a.station_code === "poller" ? "Hệ thống lấy dữ liệu (poller)" : (a.station_name || a.station_code);

function renderAlertBanner(res) {
  const b = $("alert-banner"), bd = $("alert-badge");
  if (!res.available) {
    b.textContent = "Chưa có bảng cảnh báo trong cơ sở dữ liệu (chạy lại iot-db-policy)."; b.className = "alert-banner warn";
    bd.textContent = "cảnh báo: n/a"; bd.className = "badge"; return;
  }
  const c = res.counts, cls = c.critical ? "bad" : c.firing ? "warn" : "ok";
  b.textContent = c.firing ? `${c.firing} cảnh báo đang bật (${c.critical} nghiêm trọng, ${c.warning} cảnh báo)` : "Không có cảnh báo đang bật";
  b.className = "alert-banner " + cls;
  bd.textContent = `cảnh báo: ${c.firing}`; bd.className = "badge " + cls;
}

function renderAlertFiring(list) {
  $("alerts-count").textContent = `(${list.length})`;
  $("alerts-firing").innerHTML = list.map((a) => `<li class="sev-${esc(a.severity)}" data-station="${esc(a.station_code)}">
    <strong>${esc(SEV_LABEL[a.severity] || a.severity)}</strong> · ${esc(a.title)} · ${esc(alertTarget(a))}<br>
    <span class="muted">giá trị ${fmtVal(a.value)} / ngưỡng ${fmtVal(a.threshold)} · bật từ ${vnTime(a.firing_since)} (giờ VN)</span></li>`).join("")
    || `<li class="muted">Không có cảnh báo đang bật.</li>`;
}

function renderAlertHistory(rows) {
  $("alerts-history").tBodies[0].innerHTML = rows.map((e) => `<tr class="sev-${esc(e.severity)} st-${esc(e.status)}">
    <td>${vnTime(e.event_at)}</td><td>${e.status === "FIRING" ? "BẬT (FIRING)" : "KHÔI PHỤC (RESOLVED)"}</td>
    <td>${esc(SEV_LABEL[e.severity] || e.severity)}</td><td>${esc(e.title)}<br><span class="muted">${esc(e.rule_key)}</span></td>
    <td>${esc(alertTarget(e))}</td><td class="num">${fmtVal(e.value)}</td><td class="num">${fmtVal(e.threshold)}</td></tr>`).join("")
    || `<tr><td colspan="7" class="muted">Chưa có sự kiện trong khoảng này.</td></tr>`;
}

// Vòng viền đậm quanh trạm đang có cảnh báo (nghiêm trọng thắng cảnh báo thường); gỡ khi hết.
function renderAlertHalos(firing) {
  const worst = {};
  for (const a of firing) if (worst[a.station_code] !== "critical") worst[a.station_code] = a.severity;
  for (const code of Object.keys(alertHalos)) if (!worst[code]) { map.removeLayer(alertHalos[code]); delete alertHalos[code]; }
  for (const s of data) {
    const sev = worst[s.code];
    if (!sev || s.lat == null || s.lng == null) continue;
    const color = cssVar(sev === "critical" ? "bad" : "warn");
    if (!alertHalos[s.code]) alertHalos[s.code] = L.circleMarker([s.lat, s.lng], {radius: 18, weight: 4, fill: false, interactive: false, dashArray: "4 4"}).addTo(map);
    alertHalos[s.code].setStyle({color});
  }
}

let lastFiring = [];
async function refreshAlerts() {
  try {
    const q = new URLSearchParams({hours: $("alert-hours").value});
    if ($("alert-sev").value) q.set("severity", $("alert-sev").value);
    const res = await getJson("api/alerts?" + q);
    renderAlertBanner(res); renderAlertFiring(res.firing); renderAlertHistory(res.history);
    lastFiring = res.firing; renderAlertHalos(lastFiring);
  } catch (e) {
    console.error(e); $("alert-banner").textContent = "Không tải được cảnh báo"; $("alert-banner").className = "alert-banner warn";
  }
}
$("alert-hours").onchange = $("alert-sev").onchange = refreshAlerts;
refreshAlerts(); setInterval(refreshAlerts, ALERT_REFRESH_MS);
setInterval(() => renderAlertHalos(lastFiring), 5000); // trạm tải sau lần đầu: vẽ lại vòng khi dữ liệu trạm đã có
