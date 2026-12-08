// Chi tiết 1 job: tiến độ, đếm theo trạng thái, CSDL đang chạy, log trực tiếp có lọc.
async function viewJobDetail(id) {
  const v = document.getElementById('view');
  const head = el('div', {class: 'card'}), cur = el('div', {class: 'mut'}), logBox = el('div', {class: 'log'});
  let after = 0, auto = true, lines = 0, dbIds = new Set();
  const f = {level: el('select', {}, ...['INFO', 'WARNING', 'ERROR', 'DEBUG'].map(l => el('option', {}, l))),
    db: el('input', {placeholder: 'lọc theo db_id'}), q: el('input', {placeholder: 'tìm trong nội dung'})};
  const reset = () => { after = 0; lines = 0; logBox.replaceChildren(); };
  Object.values(f).forEach(x => x.addEventListener('change', reset));
  const autoCb = el('input', {type: 'checkbox', checked: true, onchange: (e) => auto = e.target.checked});
  v.append(el('p', {}, el('a', {href: '#/jobs'}, '← Jobs')), head,
    el('div', {class: 'card'}, el('h2', {}, 'Log (theo bước)'),
      el('div', {class: 'row'}, 'Mức:', f.level, f.db, f.q, el('label', {}, autoCb, ' tự cuộn')), logBox));
  const addLine = (e) => {
    logBox.append(el('div', {class: e.level}, el('span', {class: 't'}, fmtTime(e.ts) + ' '), el('span', {class: 's'}, `[${e.step || '-'}] `),
      e.db_id ? el('span', {class: 'd', title: e.db_id}, e.db_id.slice(0, 8) + ' ') : '', e.msg));
    if (++lines > 3000) { logBox.firstChild.remove(); lines--; }
  };
  startPoll(async () => {
    const j = await api(`/api/jobs/${id}`);
    const r = jobRate(j, j.server_time), active = ['running', 'starting', 'waiting_token'].includes(j.status);
    const stopBtn = active ? el('button', {class: 'dng', onclick: async () => {
      if (confirm('Dừng job? CSDL đang chạy sẽ hoàn tất rồi dừng; có thể resume sau.')) { try { await api(`/api/jobs/${id}/stop`, {method: 'POST'}); toast('Đã gửi yêu cầu dừng'); } catch (e) { toast(e.message); } }
    }}, '■ Dừng') : '';
    const counts = Object.entries(j.counts).map(([k, n]) => el('span', {}, badge(k), ` ${fmtNum(n)}  `));
    head.replaceChildren(el('div', {class: 'row'}, el('h2', {style: 'margin:0'}, `Job ${j.id}`), badge(j.status), stopBtn),
      el('div', {class: 'mut'}, `${jobSummary(j)} · pid ${j.pid} · bắt đầu ${fmtDateTime(j.started)}${j.finished ? ' · kết thúc ' + fmtDateTime(j.finished) : ''}`),
      el('div', {style: 'margin:10px 0'}, bar(j.done, j.total), `${fmtNum(j.done)}/${fmtNum(j.total)} CSDL`,
        active ? ` · ${r.rate ? r.rate.toFixed(1) + ' CSDL/phút' : 'đang đo tốc độ'} · còn ~${fmtDur(r.eta)}` : ` · tổng ${fmtDur(r.el_)}`),
      el('div', {}, ...counts),
      j.kind === 'db' && dbIds.size === 1 ? el('div', {style: 'margin:8px 0'}, el('a', {class: 'badge b-OK', href: `#/dbs/${[...dbIds][0]}`}, '👁 Xem nội dung CSDL này (có giới hạn, theo trang)')) : '',
      j.status === 'waiting_token' ? el('div', {class: 'warnbox'}, 'Token hết hạn — job đang TẠM DỪNG và chờ token mới (kiểm tra .env mỗi 30 giây). Bấm "Đổi token" ở góc trên phải để dán token mới, job sẽ tự chạy tiếp.') : '',
      j.status === 'auth_error' ? el('div', {class: 'errbox'}, 'Token hết hạn (401). Lấy token mới từ trình duyệt, cập nhật CRAWL_TOKEN trong .env rồi bấm crawl lại — tool sẽ tiếp tục từ checkpoint.') : '',
      j.error && j.status !== 'auth_error' ? el('div', {class: 'errbox'}, j.error) : '',
      active ? el('div', {}, el('b', {}, 'Đang xử lý: '), ...(j.current.length ? j.current.map(n => el('span', {class: 'badge b-running', style: 'margin-right:6px'}, n)) : ['—'])) : '');
    const qs = new URLSearchParams({after, level: f.level.value, limit: 500});
    if (f.db.value) qs.set('db', f.db.value.trim()); if (f.q.value) qs.set('q', f.q.value);
    const ev = await api(`/api/jobs/${id}/events?${qs}`);
    ev.items.forEach(e => { addLine(e); if (e.db_id) dbIds.add(e.db_id); });
    if (ev.items.length) { after = ev.items[ev.items.length - 1].id; if (auto) logBox.scrollTop = logBox.scrollHeight; }
  }, 2000);
}
