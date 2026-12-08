// Danh sách job + hàng job dùng chung.
function jobSummary(j) {
  const p = j.params || {};
  return j.kind === 'all' ? `Toàn bộ${p.limit ? ` (limit ${p.limit})` : ''}` : `CSDL: ${p.db || ''}`;
}
function jobRate(j, now) {  // số CSDL/phút và ETA
  const el_ = ((j.finished || now) - j.started);
  const rate = el_ > 20 ? j.done / el_ * 60 : null;
  const eta = rate && j.total > j.done ? (j.total - j.done) / rate * 60 : null;
  return {rate, eta, el_};
}
function jobRow(j, now) {
  const r = jobRate(j, now);
  return el('tr', {class: 'click', onclick: () => location.hash = `#/jobs/${j.id}`},
    el('td', {class: 'mono'}, j.id), el('td', {}, jobSummary(j)), el('td', {}, badge(j.status)),
    el('td', {style: 'min-width:160px'}, bar(j.done, j.total), el('small', {class: 'mut'}, `${fmtNum(j.done)}/${fmtNum(j.total)}`)),
    el('td', {}, r.rate ? `${r.rate.toFixed(1)}/phút` : '—'), el('td', {}, ['running', 'starting', 'waiting_token'].includes(j.status) ? `ETA ${fmtDur(r.eta)}` : fmtDur(r.el_)),
    el('td', {class: 'mut'}, fmtDateTime(j.started)));
}
async function viewJobs() {
  const body = el('tbody');
  document.getElementById('view').append(el('div', {class: 'card'}, el('h2', {}, 'Jobs'),
    el('table', {}, el('thead', {}, el('tr', {}, ...['Job', 'Loại', 'Trạng thái', 'Tiến độ', 'Tốc độ', 'Thời gian', 'Bắt đầu'].map(h => el('th', {}, h)))), body)));
  startPoll(async () => {
    const r = await api('/api/jobs');
    body.replaceChildren(...(r.items.length ? r.items.map(j => jobRow(j, r.server_time))
      : [el('tr', {}, el('td', {colspan: 7, class: 'mut'}, 'Chưa có job nào. Vào tab CSDL để crawl thử 1 CSDL.'))]));
  }, 3000);
}
