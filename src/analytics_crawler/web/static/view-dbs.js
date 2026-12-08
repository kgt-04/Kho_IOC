// Danh sách CSDL (tìm kiếm / lọc trạng thái) và chi tiết 1 CSDL (bảng, preview, log, nút crawl).
async function viewDbs() {
  const v = document.getElementById('view');
  const sFromHash = new URLSearchParams((location.hash.split('?')[1] || '')).get('s') || '';
  const q = el('input', {placeholder: 'Tìm theo tên hoặc id...', style: 'min-width:320px'});
  const st = el('select', {}, el('option', {value: ''}, 'Tất cả (theo cây)'), ...STATUS_ORDER.map(s => el('option', {value: s, selected: s === sFromHash}, s)));
  const body = el('tbody'), msg = el('p', {class: 'mut'});
  const load = async () => {
    const r = await api(`/api/dbs?${new URLSearchParams({q: q.value, status: st.value, limit: 100})}`);
    body.replaceChildren(...r.items.map(d => el('tr', {class: 'click', onclick: () => location.hash = `#/dbs/${d.db_id}`},
      el('td', {}, d.name), el('td', {class: 'mut'}, d.parent || ''), el('td', {}, d.status ? badge(d.status) : el('span', {class: 'mut'}, 'chưa crawl')),
      el('td', {class: 'mut'}, d.message || ''), el('td', {class: 'mono'}, d.db_id.slice(0, 8)))));
    msg.textContent = r.items.length ? `Hiển thị ${r.items.length} kết quả (tối đa 100)` : 'Không có kết quả';
  };
  let t; q.addEventListener('input', () => { clearTimeout(t); t = setTimeout(() => load().catch(e => toast(e.message)), 300); });
  st.addEventListener('change', () => load().catch(e => toast(e.message)));
  v.append(el('div', {class: 'card'}, el('h2', {}, 'CSDL'), el('div', {class: 'row'}, q, st), msg,
    el('table', {}, el('thead', {}, el('tr', {}, ...['Tên', 'Nhóm', 'Trạng thái', 'Ghi chú', 'ID'].map(h => el('th', {}, h)))), body)));
  load().catch(e => toast(e.message));
}
const STORE_OPTS = [['full', 'Lưu đầy đủ (jsonl)'], ['gzip', 'Lưu nén (gzip)'], ['none', 'Không lưu (chỉ đếm/đối chiếu)']];
const storeSelect = (def = 'full') => el('select', {title: 'Cách lưu dòng dữ liệu'}, ...STORE_OPTS.map(([v, l]) => el('option', {value: v, selected: v === def}, l)));

async function viewDbDetail(id) {
  const v = document.getElementById('view');
  const d = await api(`/api/dbs/${id}`);
  const force = el('input', {type: 'checkbox'}), store = storeSelect(d.storage_mode);
  const viewer = el('div'), s = d.summary, r = d.result;
  const showTable = (t, total) => { viewer.replaceChildren(tableViewer(id, t, total)); viewer.scrollIntoView({behavior: 'smooth'}); };
  const crawl = el('button', {class: 'pri', onclick: async () => {
    try { const j = await api('/api/jobs', {method: 'POST', body: {db: id, with_rows: true, force: force.checked, store: store.value}}); location.hash = `#/jobs/${j.job_id}`; }
    catch (e) { toast(e.message); }
  }}, '▶ Crawl CSDL này');
  const purge = (rowsOnly) => el('button', {class: 'dng', onclick: async () => {
    if (!confirm(rowsOnly ? 'Xoá file dòng dữ liệu của CSDL này (giữ schema/summary)?' : 'Xoá TOÀN BỘ dữ liệu đã lưu của CSDL này và checkpoint?')) return;
    try { const x = await api(`/api/dbs/${id}/purge`, {method: 'POST', body: {rows_only: rowsOnly}}); toast(`Đã giải phóng ${(x.freed_bytes / 1e6).toFixed(1)}MB`); route(); } catch (e) { toast(e.message); }
  }}, rowsOnly ? 'Xoá file dòng' : 'Xoá tất cả dữ liệu');
  const liveBox = el('div');
  const liveBtn = el('button', {onclick: async () => {
    try { const x = await api(`/api/dbs/${id}/live-tables`);
      liveBox.replaceChildren(el('h2', {}, 'Bảng (lấy trực tiếp từ site, không lưu)'), x.items.length ? tablesTable(x.items.map(t => ({table: t.table, rows_on_ui: t.rows_on_ui, rows_crawled: null})), true)
        : el('p', {class: 'mut'}, 'CSDL không có bảng nào.')); } catch (e) { toast(e.message); }
  }}, '👁 Xem bảng không cần crawl');
  function tablesTable(tables, live) {
    return el('table', {}, el('thead', {}, el('tr', {}, ...['Bảng', 'Dòng (UI)', live ? '' : 'Dòng lấy được', live ? '' : 'Kết quả', ''].map(h => el('th', {}, h)))),
      ...tables.map(t => { const ok = t.rows_crawled === t.rows_on_ui;
        return el('tr', {}, el('td', {}, t.table), el('td', {}, fmtNum(t.rows_on_ui)),
          el('td', {}, live ? '' : t.rows_crawled === null ? '—' : fmtNum(t.rows_crawled)),
          el('td', {}, live ? '' : t.error ? badge('ERROR') : t.rows_crawled === null ? '' : badge(ok ? 'OK' : 'MISMATCH'), !live && t.error ? ` ${t.error}` : ''),
          el('td', {}, el('button', {onclick: () => showTable(t.table, t.rows_on_ui)}, 'Xem dữ liệu')));
      }));
  }
  v.append(el('p', {}, el('a', {href: '#/dbs'}, '← CSDL')),
    el('div', {class: 'card'}, el('h2', {}, d.node.name), el('div', {class: 'mut'}, `${d.node.parent || ''} · ${id}`),
      el('div', {class: 'row', style: 'margin-top:10px'}, r ? badge(r.status) : el('span', {class: 'badge'}, 'chưa crawl'), r ? r.message : ''),
      el('div', {class: 'row'}, store, crawl, el('label', {}, force, ' --force'), liveBtn, ...(s ? [purge(true), purge(false)] : [])),
      d.info ? el('div', {class: 'mut'}, `Theo UI: ${d.info.summary.totalTables} bảng · ${fmtNum(d.info.summary.totalRecords)} dòng · ${fmtNum(d.info.info.totalSize)} byte`) : ''),
    liveBox,
    s ? el('div', {class: 'card'}, el('h2', {}, 'Bảng đã crawl'), s.tables.length ? tablesTable(s.tables, false) : el('p', {class: 'mut'}, 'CSDL không có bảng nào.')) : '',
    viewer,
    el('div', {class: 'card'}, el('h2', {}, 'Log các lần crawl CSDL này'), el('div', {class: 'log'},
      ...(d.events.length ? d.events.map(e => el('div', {class: e.level}, el('span', {class: 't'}, fmtDateTime(e.ts) + ' '), el('span', {class: 's'}, `[${e.step}] `), e.msg))
        : [el('div', {}, 'Chưa có log cho CSDL này.')]))));
}
