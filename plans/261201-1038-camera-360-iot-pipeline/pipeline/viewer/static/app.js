// Viewer: bản đồ Leaflet + danh sách + biểu đồ. Tự làm mới mỗi 15 giây.
const REFRESH_MS = 15000;
const $ = (id) => document.getElementById(id);
// Dữ liệu từ API đối tác là không tin cậy: luôn escape trước khi đưa vào HTML/tooltip.
const esc = (v) => String(v ?? "").replace(/[&<>"']/g, (c) => ({"&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;"}[c]));
let chartSeq = 0;  // bỏ qua kết quả biểu đồ trả về muộn của trạm/chỉ số đã bị đổi
const map = L.map("map").setView([16, 106], 5);
L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {maxZoom: 18, attribution: "© OpenStreetMap"}).addTo(map);
const markers = {};
let selected = null, chart = null, fitted = false, data = [];

const color = (s) => s.connection_status !== "ONLINE" ? "var(--bad)" : s.stale ? "var(--warn)" : "var(--ok)";
const fmtAge = (sec) => sec == null ? "chưa có" : sec < 90 ? `${sec} giây trước` : sec < 5400 ? `${Math.round(sec / 60)} phút trước` : sec < 172800 ? `${Math.round(sec / 3600)} giờ trước` : `${Math.round(sec / 86400)} ngày trước`;
const TZ = "Asia/Ho_Chi_Minh";
const vnTime = (ts) => ts ? new Date(ts).toLocaleString("vi-VN", {timeZone: TZ, hour: "2-digit", minute: "2-digit", day: "2-digit", month: "2-digit", year: "numeric"}) : "chưa có";
const fmtVal = (v) => v == null ? "–" : (Math.round(v * 100) / 100).toString();

async function getJson(url) {
  const r = await fetch(url);
  if (!r.ok) throw new Error(`${url}: HTTP ${r.status}`);
  return r.json();
}

async function refreshHealth() {
  const el = $("health");
  try {
    const h = await getJson("api/health");
    const age = h.success_age_sec;
    el.textContent = age == null ? "poller chưa chạy" : `poller: ${fmtAge(age)}`;
    el.className = "badge " + (age == null || age > 300 ? "bad" : h.last_error ? "warn" : "ok");
    el.title = h.last_error || "";
  } catch (e) { el.textContent = "mất kết nối viewer"; el.className = "badge bad"; }
}

function renderMarkers() {
  for (const s of data) {
    if (s.lat == null || s.lng == null) continue;
    const c = getComputedStyle(document.body).getPropertyValue("--" + (s.connection_status !== "ONLINE" ? "bad" : s.stale ? "warn" : "ok")).trim();
    let m = markers[s.code];
    if (!m) {
      m = markers[s.code] = L.circleMarker([s.lat, s.lng], {radius: 10, weight: 2, fillOpacity: .85}).addTo(map);
      m.on("click", () => select(s.code));
    }
    m.setStyle({color: c, fillColor: c});
    m.bindTooltip(`${esc(s.name)}<br>${esc(s.connection_status)}<br>đo lúc ${vnTime(s.latest_measured_at)} (${fmtAge(s.data_age_sec)})`);
  }
  if (!fitted && data.some((s) => s.lat != null)) {
    map.fitBounds(L.latLngBounds(data.filter((s) => s.lat != null).map((s) => [s.lat, s.lng])).pad(0.5), {maxZoom: 11});
    fitted = true;
  }
}

function renderList() {
  $("count").textContent = `(${data.length})`;
  $("stations").innerHTML = data.map((s) => `<li data-code="${esc(s.code)}" class="${s.code === selected ? "sel" : ""}">
    <span class="dot" style="background:${color(s)}"></span><span>${esc(s.name)}<br><span class="muted">${esc(s.connection_status)} · đo lúc ${vnTime(s.latest_measured_at)}</span></span></li>`).join("");
  document.querySelectorAll("#stations li").forEach((li) => li.onclick = () => select(li.dataset.code));
}

function renderDetail() {
  const s = data.find((x) => x.code === selected);
  $("detail").hidden = !s;
  if (!s) return;
  $("d-name").textContent = s.name;
  $("d-meta").textContent = `${s.code} · ${s.address || ""} · đo lần cuối lúc ${vnTime(s.latest_measured_at)} (${fmtAge(s.data_age_sec)}) giờ VN`;
  $("d-params").innerHTML = s.params.map((p) => `<tr><td>${esc(p.param_name || p.param_code)}</td><td>${fmtVal(p.value)} ${esc(p.unit)}</td></tr>`).join("");
  const sel = $("param"), cur = sel.value;
  sel.innerHTML = s.params.map((p) => `<option value="${esc(p.param_code)}">${esc(p.param_name || p.param_code)}</option>`).join("");
  sel.value = s.params.some((p) => p.param_code === cur) ? cur : (s.params.find((p) => p.param_code === "PM2.5") || s.params[0] || {}).param_code;
}

async function renderChart() {
  if (!selected || !$("param").value) return;
  const seq = ++chartSeq, st = selected, pm = $("param").value;
  const pts = await getJson(`api/series?station=${encodeURIComponent(selected)}&param=${encodeURIComponent($("param").value)}&hours=${$("hours").value}`);
  if (seq !== chartSeq || st !== selected || pm !== $("param").value) return;
  $("chart-empty").hidden = pts.length > 0;
  const labels = pts.map((p) => new Date(p.t).toLocaleString("vi-VN", {timeZone: TZ, day: "2-digit", month: "2-digit", hour: "2-digit", minute: "2-digit"}));
  const ds = {label: $("param").selectedOptions[0]?.text, data: pts.map((p) => p.v), borderColor: "#2f5d9b", pointRadius: pts.length > 80 ? 0 : 3, tension: .2};
  if (chart) { chart.data.labels = labels; chart.data.datasets = [ds]; chart.update("none"); return; }
  chart = new Chart($("chart"), {type: "line", data: {labels, datasets: [ds]},
    options: {plugins: {legend: {display: false}}, scales: {x: {ticks: {maxTicksLimit: 6, maxRotation: 0}}}}});
}

function select(code) { selected = code; renderList(); renderDetail(); renderChart().catch(console.error);
  const s = data.find((x) => x.code === code); if (s && s.lat != null) map.panTo([s.lat, s.lng]); }

async function refresh() {
  await refreshHealth();
  try {
    data = await getJson("api/stations");
    if (!selected && data.length) selected = data[0].code;
    renderMarkers(); renderList(); renderDetail(); await renderChart();
    $("updated").textContent = "cập nhật " + new Date().toLocaleTimeString("vi-VN", {timeZone: TZ}) + " (giờ VN)";
  } catch (e) { console.error(e); $("updated").textContent = "lỗi tải dữ liệu"; }
}
$("param").onchange = $("hours").onchange = () => renderChart().catch(console.error);
refresh(); setInterval(refresh, REFRESH_MS);
