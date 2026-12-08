// Tổng quan: số liệu toàn cục, phân bố trạng thái, job đang chạy, nút crawl toàn bộ.
const STATUS_ORDER = ['OK', 'EMPTY', 'EMPTY_TABLES', 'MISMATCH', 'PARTIAL', 'ERROR'];
async function viewOverview() {
  const v = document.getElementById('view');
  const stats = el('div', {class: 'grid'}), dist = el('div'), running = el('div'), tokenWarn = el('div');
  const store = storeSelect('full'), diskInfo = el('div', {class: 'mut', style: 'margin-top:8px'});
  const startAll = el('button', {class: 'pri', onclick: async () => {
    if (!confirm('Crawl TOÀN BỘ CSDL (có lấy dòng dữ liệu)? Mất vài giờ, đã crawl sẽ được bỏ qua (resume).')) return;
    try { const r = await api('/api/jobs', {method: 'POST', body: {with_rows: true, store: store.value}}); location.hash = `#/jobs/${r.job_id}`; }
    catch (e) { toast(e.message); }
  }}, '▶ Crawl toàn bộ (resume)');
  v.append(tokenWarn, el('div', {class: 'card'}, el('div', {class: 'row'}, el('h2', {style: 'margin:0'}, 'Tổng quan'), store, startAll), stats, diskInfo),
    el('div', {class: 'card'}, el('h2', {}, 'Kết quả theo trạng thái (đã crawl có summary)'), dist),
    el('div', {class: 'card'}, el('h2', {}, 'Job đang chạy'), running));
  startPoll(async () => {
    const o = await api('/api/overview');
    renderToken(o.token);
    const g = o.storage;
    diskInfo.textContent = `Chế độ lưu mặc định (.env): ${g.mode} · ổ trống ${g.free_gb}GB (job tự dừng khi < ${g.min_free_gb}GB${g.max_data_gb ? `, hoặc ghi > ${g.max_data_gb}GB` : ''}) · dòng lưu tại ${g.rows_dir}`;
    const res = o.results, nRes = Object.values(res).reduce((a, x) => a + x.n, 0);
    const done = o.checkpoint.done || 0, failed = o.checkpoint.failed || 0;
    const card = (n, l) => el('div', {class: 'stat'}, el('b', {}, fmtNum(n)), el('span', {}, l));
    stats.replaceChildren(card(o.total_dbs, 'CSDL trong cây'), card(o.groups, 'nhóm phân vùng'),
      card(done, 'CSDL đã crawl xong'), card(failed, 'CSDL lỗi (checkpoint)'),
      card(Math.max(0, o.total_dbs - done - failed), 'chưa crawl'),
      card(Object.values(res).reduce((a, x) => a + (x.rows_got || 0), 0), 'dòng dữ liệu đã lấy'));
    tokenWarn.replaceChildren(...(o.token.valid && o.token.remaining < 1800
      ? [el('div', {class: 'warnbox'}, o.token.remaining > 0 ? `Token sắp hết hạn (${fmtDur(o.token.remaining)}). Lấy token mới → cập nhật .env → chạy lại job.`
        : 'Token đã hết hạn — job sẽ dừng với lỗi 401. Cập nhật CRAWL_TOKEN trong .env rồi chạy lại.')] : []));
    dist.replaceChildren(nRes ? el('table', {}, el('tr', {}, el('th', {}, 'Trạng thái'), el('th', {}, 'Ý nghĩa'), el('th', {}, 'Số CSDL'), el('th', {}, 'Dòng đã lấy')),
      ...STATUS_ORDER.filter(s => res[s]).map(s => el('tr', {class: 'click', onclick: () => location.hash = `#/dbs?s=${s}`},
        el('td', {}, badge(s)), el('td', {class: 'mut'}, STATUS_HELP[s]), el('td', {}, fmtNum(res[s].n)), el('td', {}, fmtNum(res[s].rows_got)))))
      : el('p', {class: 'mut'}, 'Chưa có kết quả nào.'));
    running.replaceChildren(o.running.length ? el('table', {}, ...o.running.map(j => jobRow(j, o.server_time)))
      : el('p', {class: 'mut'}, 'Không có job nào đang chạy.'));
  }, 3000);
}
