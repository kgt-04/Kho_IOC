// Dashboard HTML trạm quan trắc: bản đồ Leaflet, bảng trạng thái, giá trị mới nhất, biểu đồ, heartbeat.
// Tự làm mới mỗi 15 giây. Giờ hiển thị = giờ Việt Nam; DB lưu UTC.
const REFRESH_MS = 15000;
const TZ = "Asia/Ho_Chi_Minh";
const $ = (id) => document.getElementById(id);
// Dữ liệu từ API đối tác là không tin cậy: luôn escape trước khi đưa vào HTML/tooltip.
const esc = (v) => String(v ?? "").replace(/[&<>"']/g, (c) => ({"&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;"}[c]));
const fmtAge = (sec) => sec == null ? "chưa có" : sec < 90 ? `${sec} giây trước` : sec < 5400 ? `${Math.round(sec / 60)} phút trước` : sec < 172800 ? `${Math.round(sec / 3600)} giờ trước` : `${Math.round(sec / 86400)} ngày trước`;
const vnTime = (ts) => ts ? new Date(ts).toLocaleString("vi-VN", {timeZone: TZ, hour: "2-digit", minute: "2-digit", second: "2-digit", day: "2-digit", month: "2-digit", year: "numeric"}) : "chưa có";
const fmtVal = (v) => v == null ? "–" : (Math.round(v * 100) / 100).toString();
const stateOf = (s) => s.connection_status !== "ONLINE" ? "bad" : s.stale ? "warn" : "ok";
const cssVar = (n) => getComputedStyle(document.body).getPropertyValue("--" + n).trim();

// Mặc định hiển thị TOÀN VIỆT NAM (trung tâm ~16°N, 106°E, zoom 6); cho thu/phóng tự do từ zoom 5 (cả khu vực) tới 18.
const VN_VIEW = {center: [16.0, 106.3], zoom: 6};
const map = L.map("map", {minZoom: 5, maxBounds: [[2, 94], [29, 121]], maxBoundsViscosity: 0.6, worldCopyJump: false})
  .setView(VN_VIEW.center, VN_VIEW.zoom);
// Nền bản đồ lấy từ máy chủ ô OpenStreetMap công cộng (cần Internet). Lên production nên dùng máy chủ ô riêng/offline.
L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {minZoom: 5, maxZoom: 18, attribution: "© OpenStreetMap"}).addTo(map);
// Khung bản đồ đổi kích thước sau khi khởi tạo (bố cục lưới) -> phải báo Leaflet tính lại, nếu không chỉ vẽ ô gạch cho kích thước cũ.
const mapEl = document.getElementById("map");
if (window.ResizeObserver) new ResizeObserver(() => map.invalidateSize()).observe(mapEl);
window.addEventListener("load", () => map.invalidateSize());
window.addEventListener("resize", () => map.invalidateSize());
let stationBounds = null;
const viewCtl = L.control({position: "topleft"});
viewCtl.onAdd = () => {
  const d = L.DomUtil.create("div", "leaflet-bar map-views");
  d.innerHTML = '<a href="#" id="map-vn" title="Xem toàn Việt Nam">VN</a><a href="#" id="map-st" title="Phóng tới các trạm">Trạm</a>';
  L.DomEvent.disableClickPropagation(d);
  d.querySelector("#map-vn").onclick = (e) => { e.preventDefault(); map.setView(VN_VIEW.center, VN_VIEW.zoom); };
  d.querySelector("#map-st").onclick = (e) => { e.preventDefault(); if (stationBounds) map.fitBounds(stationBounds, {maxZoom: 11}); };
  return d;
};
viewCtl.addTo(map);
const markers = {};
let selected = null, chart = null, fitted = false, data = [], chartSeq = 0;

async function getJson(url) {
  const r = await fetch(url);
  if (!r.ok) throw new Error(`${url}: HTTP ${r.status}`);
  return r.json();
}

async function refreshHealth() {
  const el = $("health"), hb = $("heartbeat");
  try {
    const h = await getJson("api/health");
    const age = h.success_age_sec;
    el.textContent = age == null ? "poller chưa chạy" : `poller: ${fmtAge(age)}`;
    el.className = "badge " + (age == null || age > 300 ? "bad" : h.last_error ? "warn" : "ok");
    el.title = h.last_error || "";
    hb.innerHTML = [
      ["Lần lấy thành công cuối", `${vnTime(h.last_success_at)} (${fmtAge(age)})`],
      ["Lần thử cuối", vnTime(h.last_attempt_at)],
      ["Chu kỳ OK / lỗi", `${h.cycles_ok} / ${h.cycles_failed}`],
      ["Số trạm thấy", h.stations_seen ?? "–"],
      ["Thời gian 1 chu kỳ", h.last_cycle_ms == null ? "–" : `${h.last_cycle_ms} ms`],
      ["Lỗi gần nhất", h.last_error || "không"],
    ].map(([k, v]) => `<dt>${k}</dt><dd>${esc(v)}</dd>`).join("");
  } catch (e) { el.textContent = "mất kết nối viewer"; el.className = "badge bad"; }
}

function renderMarkers() {
  for (const s of data) {
    if (s.lat == null || s.lng == null) continue;
    const c = cssVar(stateOf(s));
    let m = markers[s.code];
    if (!m) {
      m = markers[s.code] = L.circleMarker([s.lat, s.lng], {radius: 10, weight: 2, fillOpacity: .85}).addTo(map);
      m.on("click", () => select(s.code));
    }
    m.setStyle({color: c, fillColor: c});
    m.bindTooltip(`${esc(s.name)}<br>${esc(s.connection_status)}<br>đo lúc ${vnTime(s.latest_measured_at)} (${fmtAge(s.data_age_sec)})`);
  }
  const pts = data.filter((s) => s.lat != null);
  if (pts.length) stationBounds = L.latLngBounds(pts.map((s) => [s.lat, s.lng])).pad(0.5);  // dùng cho nút "Trạm"; KHÔNG tự phóng, giữ cả Việt Nam
}

function renderStations() {
  $("count").textContent = `(${data.length})`;
  $("stations").tBodies[0].innerHTML = data.map((s) => `<tr class="row-click ${s.code === selected ? "sel" : ""}" data-code="${esc(s.code)}">
    <td><span class="dot" style="background:${cssVar(stateOf(s))}"></span></td>
    <td>${esc(s.name)}<br><span class="muted">${esc(s.code)}</span></td><td>${esc(s.connection_status)}${s.stale ? " · dữ liệu cũ" : ""}</td>
    <td>${vnTime(s.latest_measured_at)}</td><td>${fmtAge(s.data_age_sec)}</td></tr>`).join("");
  document.querySelectorAll("#stations tbody tr").forEach((tr) => tr.onclick = () => select(tr.dataset.code));
}

function renderLatest() {
  $("latest").tBodies[0].innerHTML = data.flatMap((s) => s.params.map((p) => `<tr>
    <td>${esc(s.name)}</td><td>${esc(p.param_name || p.param_code)}</td><td class="num">${fmtVal(p.value)}</td>
    <td>${esc(p.unit)}</td><td>${vnTime(p.measured_at)}</td></tr>`)).join("")
    || `<tr><td colspan="5" class="muted">Chưa có số đo.</td></tr>`;
}

function renderSelectors() {
  const st = $("station"), keep = st.value;
  st.innerHTML = data.map((s) => `<option value="${esc(s.code)}">${esc(s.name)}</option>`).join("");
  st.value = selected || keep;
  const s = data.find((x) => x.code === selected);
  const pm = $("param"), cur = pm.value, params = s ? s.params : [];
  pm.innerHTML = params.map((p) => `<option value="${esc(p.param_code)}">${esc(p.param_name || p.param_code)} (${esc(p.unit)})</option>`).join("");
  pm.value = params.some((p) => p.param_code === cur) ? cur : (params.find((p) => p.param_code === "PM2.5") || params[0] || {}).param_code;
  $("d-name").textContent = s ? `Chuỗi thời gian – ${s.name}` : "Biểu đồ chuỗi thời gian";
}

async function renderChart() {
  if (!selected || !$("param").value) return;
  const seq = ++chartSeq, st = selected, pm = $("param").value;
  const pts = await getJson(`api/series?station=${encodeURIComponent(st)}&param=${encodeURIComponent(pm)}&hours=${$("hours").value}`);
  if (seq !== chartSeq) return;  // bỏ kết quả muộn của lựa chọn cũ
  $("chart-empty").hidden = pts.length > 0;
  const labels = pts.map((p) => new Date(p.t).toLocaleString("vi-VN", {timeZone: TZ, day: "2-digit", month: "2-digit", hour: "2-digit", minute: "2-digit"}));
  const ds = {label: $("param").selectedOptions[0]?.text, data: pts.map((p) => p.v), borderColor: "#2f5d9b", pointRadius: pts.length > 80 ? 0 : 3, tension: .2};
  if (chart) { chart.data.labels = labels; chart.data.datasets = [ds]; chart.update("none"); return; }
  chart = new Chart($("chart"), {type: "line", data: {labels, datasets: [ds]},
    options: {maintainAspectRatio: false, plugins: {legend: {display: false}}, scales: {x: {ticks: {maxTicksLimit: 8, maxRotation: 0}}}}});
}

function select(code) {
  selected = code; renderStations(); renderSelectors(); renderChart().catch(console.error);
  const s = data.find((x) => x.code === code); if (s && s.lat != null) map.panTo([s.lat, s.lng]);
}

async function refresh() {
  await refreshHealth();
  try {
    data = await getJson("api/stations");
    if (!selected && data.length) selected = data[0].code;
    renderMarkers(); renderStations(); renderLatest(); renderSelectors(); await renderChart();
    $("updated").textContent = "cập nhật " + new Date().toLocaleTimeString("vi-VN", {timeZone: TZ}) + " (giờ VN)";
  } catch (e) { console.error(e); $("updated").textContent = "lỗi tải dữ liệu"; }
}
$("station").onchange = (e) => select(e.target.value);
$("param").onchange = $("hours").onchange = () => renderChart().catch(console.error);
refresh(); setInterval(refresh, REFRESH_MS);
