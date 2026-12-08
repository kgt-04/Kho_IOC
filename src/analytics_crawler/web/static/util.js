// Tiện ích dùng chung: dựng DOM an toàn (không innerHTML với dữ liệu từ server), gọi API, định dạng.
const el = (tag, props = {}, ...kids) => {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(props || {})) {
    if (k === 'class') e.className = v;
    else if (k.startsWith('on')) e.addEventListener(k.slice(2), v);
    else if (v !== null && v !== undefined && v !== false) e.setAttribute(k, v === true ? '' : v);
  }
  for (const c of kids.flat()) if (c !== null && c !== undefined && c !== false) e.append(c.nodeType ? c : String(c));
  return e;
};
async function api(path, opts = {}) {
  const r = await fetch(path, {
    method: opts.method || 'GET', cache: 'no-store',
    headers: {'Content-Type': 'application/json', 'X-Requested-With': 'crawler-ui'},
    body: opts.body ? JSON.stringify(opts.body) : undefined,
  });
  const j = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(j.error || `HTTP ${r.status}`);
  return j;
}
const toast = (m) => { const t = document.getElementById('toast'); t.textContent = m; t.style.display = 'block';
  clearTimeout(toast.t); toast.t = setTimeout(() => t.style.display = 'none', 5000); };
const fmtNum = (n) => (n ?? 0).toLocaleString('vi-VN');
const fmtTime = (s) => s ? new Date(s * 1000).toLocaleTimeString('vi-VN') : '—';
const fmtDateTime = (s) => s ? new Date(s * 1000).toLocaleString('vi-VN') : '—';
function fmtDur(sec) {
  if (sec === null || sec === undefined || !isFinite(sec) || sec < 0) return '—';
  sec = Math.round(sec); const h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), s = sec % 60;
  return h ? `${h}g ${m}p` : m ? `${m}p ${s}s` : `${s}s`;
}
const badge = (s) => el('span', {class: `badge b-${s}`}, s || '—');
const bar = (done, total) => el('div', {class: 'bar'}, el('i', {class: 'p', style: `width:${total ? Math.min(100, done / total * 100) : 0}%`}));
const STATUS_HELP = {OK: 'Đủ dữ liệu, khớp số dòng', EMPTY: 'CSDL không có bảng', EMPTY_TABLES: 'Có bảng nhưng 0 dòng',
  MISMATCH: 'Lệch số dòng so với giao diện', PARTIAL: 'Một số bảng lỗi', ERROR: 'Lỗi khi crawl'};
// Vòng poll: huỷ khi đổi view
let pollTimer = null;
function startPoll(fn, ms) { stopPoll(); const run = async () => { try { await fn(); } catch (e) { toast(e.message); } };
  run(); pollTimer = setInterval(run, ms); }
function stopPoll() { if (pollTimer) clearInterval(pollTimer); pollTimer = null; }
