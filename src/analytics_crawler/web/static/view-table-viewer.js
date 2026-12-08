// Xem dòng dữ liệu theo trang (giới hạn 200 dòng/lần, ô dài bị cắt). Nguồn: file đã lưu hoặc lấy trực tiếp từ site.
function tableViewer(dbId, table, total) {
  let offset = 0, limit = 50;
  const info = el('span', {class: 'mut'}), grid = el('div', {style: 'overflow:auto;max-height:520px'});
  const sel = el('select', {onchange: (e) => { limit = +e.target.value; offset = 0; load(); }},
    ...[20, 50, 100, 200].map(n => el('option', {value: n, selected: n === limit}, `${n} dòng/trang`)));
  const prev = el('button', {onclick: () => { offset = Math.max(0, offset - limit); load(); }}, '◀ Trước');
  const next = el('button', {onclick: () => { offset += limit; load(); }}, 'Sau ▶');
  async function load() {
    prev.disabled = next.disabled = true;
    try {
      const r = await api(`/api/dbs/${dbId}/tables/${encodeURIComponent(table)}/rows?offset=${offset}&limit=${limit}`);
      offset = r.offset; const t = r.total ?? total;
      const cols = [...new Set(r.rows.flatMap(x => Object.keys(x)))];
      grid.replaceChildren(r.rows.length ? el('table', {}, el('thead', {}, el('tr', {}, el('th', {}, '#'), ...cols.map(c => el('th', {}, c)))),
        el('tbody', {}, ...r.rows.map((x, i) => el('tr', {}, el('td', {class: 'mut'}, offset + i + 1),
          ...cols.map(c => el('td', {class: 'mono'}, x[c] === null || x[c] === undefined ? el('span', {class: 'mut'}, 'null') : String(x[c]))))))) : el('p', {class: 'mut'}, 'Không có dòng nào ở trang này.'));
      info.replaceChildren(badge(r.source === 'file' ? 'OK' : 'running'), ` nguồn: ${r.source === 'file' ? 'file đã lưu' : 'lấy trực tiếp từ site (không ghi đĩa)'} · dòng ${fmtNum(offset + 1)}–${fmtNum(offset + r.rows.length)}${t ? ' / ' + fmtNum(t) : ''}`);
      prev.disabled = offset === 0; next.disabled = r.rows.length < limit || (t && offset + limit >= t);
    } catch (e) { grid.replaceChildren(el('div', {class: 'errbox'}, e.message)); prev.disabled = offset === 0; }
  }
  load();
  return el('div', {class: 'card'}, el('h2', {}, `Dữ liệu: ${table}`), el('div', {class: 'row'}, sel, prev, next, info), grid);
}
