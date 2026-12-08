// Router theo location.hash + thanh token.
const routes = [
  [/^#\/overview$/, 'overview', () => viewOverview()],
  [/^#\/jobs$/, 'jobs', () => viewJobs()],
  [/^#\/jobs\/([\w.-]+)$/, 'jobs', (m) => viewJobDetail(m[1])],
  [/^#\/dbs$/, 'dbs', () => viewDbs()],
  [/^#\/dbs\/([0-9a-fA-F-]{36})$/, 'dbs', (m) => viewDbDetail(m[1])],
];
function route() {
  stopPoll();
  const h = (location.hash || '#/overview').split('?')[0];
  const hit = routes.map(([re, tab, fn]) => [re.exec(h), tab, fn]).find(([m]) => m);
  document.querySelectorAll('nav a').forEach(a => a.classList.toggle('on', hit && a.dataset.tab === hit[1]));
  const v = document.getElementById('view'); v.replaceChildren();
  if (hit) Promise.resolve(hit[2](hit[0])).catch(e => v.append(el('div', {class: 'errbox'}, e.message))); else v.append(el('p', {}, 'Không tìm thấy trang'));
}
function renderToken(t) {
  const box = document.getElementById('token');
  if (!t || !t.present) return box.replaceChildren(el('span', {class: 'badge b-ERROR'}, 'Chưa có CRAWL_TOKEN trong .env'));
  if (!t.valid) return box.replaceChildren(el('span', {class: 'badge b-ERROR'}, t.error));
  const ok = t.remaining > 0;
  box.replaceChildren(el('span', {class: `badge ${t.remaining > 1800 ? 'b-OK' : 'b-ERROR'}`},
    ok ? `Token còn ${fmtDur(t.remaining)}` : 'Token ĐÃ HẾT HẠN'),
    el('span', {class: 'mut'}, ` hết hạn ${fmtDateTime(t.exp)} · `),
    el('span', {class: `badge ${t.auto_refresh ? 'b-OK' : 'b-WARNING'}`, title: 'Cần CRAWL_REFRESH_TOKEN + CRAWL_USERNAME'}, t.auto_refresh ? 'Tự làm mới: BẬT' : 'Tự làm mới: TẮT'));
}
async function tokenLoop() { try { renderToken(await api('/api/token')); } catch (e) {} }
window.addEventListener('hashchange', route);
route(); tokenLoop(); setInterval(tokenLoop, 30000);
document.getElementById('tokenBtn').addEventListener('click', async () => {
  const t = prompt('Dán token mới (JWT) — sẽ ghi vào .env; job đang chờ sẽ tự chạy tiếp:');
  if (!t) return;
  try { const r = await api('/api/token', {method: 'POST', body: {token: t.trim().replace(/^["']|["']$/g, '')}}); renderToken(r); toast('Đã cập nhật token'); }
  catch (e) { toast(e.message); }
});
document.getElementById('autoBtn').addEventListener('click', async () => {
  const username = prompt('userName — chạy trong Console của web: JSON.parse(localStorage.C_USER_DATA).userName');
  if (!username) return;
  const refresh_token = prompt('refreshToken — chạy trong Console: localStorage.getItem("refreshToken")');
  if (!refresh_token) return;
  try { renderToken(await api('/api/token', {method: 'POST', body: {username: username.trim(), refresh_token: refresh_token.trim().replace(/^["']|["']$/g, '')}})); toast('Đã lưu — tool sẽ tự làm mới token trước khi hết hạn'); }
  catch (e) { toast(e.message); }
});
