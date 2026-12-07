// Vẽ trang từ kết quả compute() (app.js). Chỉ dùng textContent (không innerHTML) để dữ liệu từ DB không chèn được mã.
const LV = { xanh: "Tốt", vang: "Chú ý", do: "Lỗi", xam: "Chưa có" };
function el(tag, cls, text, kids) {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (text != null) e.textContent = text;
  (kids || []).forEach((k) => e.appendChild(k));
  return e;
}
const badge = (lv, text) => el("span", "the " + lv, text || LV[lv]);
function table(heads, rows, rowLv) {
  const tb = el("tbody");
  rows.forEach((r, i) => {
    const tr = el("tr", rowLv ? rowLv[i] : "");
    r.forEach((c) => { const td = el("td"); td.appendChild(c instanceof Node ? c : document.createTextNode(c == null ? "" : c)); tr.appendChild(td); });
    tb.appendChild(tr);
  });
  return el("div", "cuon", null, [el("table", "", null, [el("thead", "", null, [el("tr", "", null, heads.map((h) => el("th", "", h)))]), tb])]);
}
function card(title, lv, say, kids) {
  return el("section", "khoi " + lv, null, [el("h2", "", null, [document.createTextNode(title + " "), badge(lv)]), el("p", "y", say), ...kids]);
}
const none = (t) => el("p", "nho", t);
const ramBar = (used, lim) => {
  const p = lim ? Math.min(100, Math.round((used / lim) * 100)) : 0, b = el("span", "thanh " + (p > 90 ? "do" : p > 75 ? "vang" : ""), null, [el("i")]);
  b.firstChild.style.width = p + "%";
  return b;
};

function render(R, a, h) {
  $("cap-nhat").textContent = a.tao_luc ? `Số liệu Airflow lập lúc ${when(a.tao_luc)} (${ago(a.tao_luc)}); số liệu máy chủ lúc ${when(h.tao_luc)} (${ago(h.tao_luc)}).` : "Chưa có số liệu: DAG trang_thai_he_thong chưa chạy lần nào.";
  const all = a.tao_luc ? R.all : "xam";
  $("tong").className = "tong " + (R.freshAll && a.tao_luc ? "do" : all);
  $("tong").textContent = !a.tao_luc ? "Chưa có số liệu để đánh giá." : R.freshAll ? "Số liệu trên trang đã cũ hơn 15 phút: DAG trang_thai_he_thong có thể đang lỗi, hãy kiểm tra trong Airflow." :
    { xanh: "Hệ thống bình thường.", vang: "Hệ thống chạy được nhưng có mục cần xem (các khối màu vàng).", do: "Có mục cần xử lý ngay (các khối màu đỏ).", xam: "Chưa đủ số liệu." }[all];
  const host = location.hostname || "127.0.0.1";
  const links = [["Airflow (pipeline)", 8085], ["OpenMetadata (danh mục, chất lượng)", 8585], ["Superset (dashboard)", 8088], ["Trang IoT", 8800]];
  $("lien-ket").replaceChildren(...links.map(([t, p]) => { const x = el("a", "", t); x.href = `http://${host}:${p}/`; x.target = "_blank"; return x; }));

  const main = [];
  // (a)
  const order = ["Pipeline dữ liệu", "Giám sát và nạp liên tục", "Demo và thử nghiệm"];
  const dagRows = [...R.dag].sort((x, y) => RANK[y.lv[0]] - RANK[x.lv[0]] || order.indexOf(groupOf(x.d.dag)) - order.indexOf(groupOf(y.d.dag)) || x.d.dag.localeCompare(y.d.dag));
  main.push(card("1. Các DAG pipeline", R.dagLv, R.dagSay, [R.dag.length ? table(["DAG", "Nhóm", "Kết quả lần cuối", "Lúc", "Giải thích"],
    dagRows.map(({ d, lv }) => [d.dag, groupOf(d.dag), el("span", "", null, [badge(lv[0], d.lan_cuoi === "success" ? "Thành công" : d.lan_cuoi === "failed" ? "Lỗi" : "-"), ...(d.dang_chay ? [document.createTextNode(" "), badge("xanhduong", "Đang chạy")] : [])]), `${when(d.ket_thuc)} (${ago(d.ket_thuc)})`, lv[1]]), dagRows.map((x) => x.lv[0])) : none("Chưa có số liệu.")]));
  // (b)
  const t = a.kiem_tra, om = R.om, k = [];
  if (t) {
    k.push(el("p", "", `Theo nhật ký lần chạy dbt gần nhất (${when(t.ghi_luc)}): tổng ${t.tong}, đạt ${t.pass}, cảnh báo ${t.warn}, lỗi ${t.fail + t.error}.`));
    k.push(t.loi.length ? table(["Phép kiểm tra chưa đạt", "Mức"], t.loi.map((x) => [x.test, badge(x.ket_qua === "warn" ? "vang" : "do", x.ket_qua === "warn" ? "Cảnh báo" : "Lỗi")])) : none("Không có phép kiểm tra nào chưa đạt."));
  }
  if (om) {
    const n = om.test, bad = om.bang_loi.length ? ` Bảng có test lỗi: ${om.bang_loi.map((b) => b.split(".").slice(-2).join(".")).join(", ")}.` : "";
    k.push(el("p", "nho", `Trong OpenMetadata: ${om.so_test} test (đạt ${n.Success || 0}, lỗi ${n.Failed || 0}).${bad} Chứng nhận bảng: ${Object.entries(om.chung_nhan).map(([a2, b]) => a2 + " " + b).join(", ") || "chưa có"}. (Lưu ý: dbt "cảnh báo" được OpenMetadata tính là "lỗi".)`));
  }
  main.push(card("2. Kiểm tra chất lượng dữ liệu", R.testLv, R.testSay, k.length ? k : [none("Chưa có số liệu.")]));
  // (c)
  const c = [];
  const rows = [...R.al.map((x) => [x.nguon, x.tieu_de, x.tram, x.muc, when(x.tu_luc)]), ...R.con.map((x) => ["CDC", "Connector " + x.ten + ": " + x.trang_thai, "", "critical", ""]), ...R.inc.map((x) => ["OpenMetadata", "Sự cố chất lượng: " + x.test, x.trang_thai, "chú ý", ""])];
  c.push(rows.length ? table(["Nguồn", "Cảnh báo", "Chi tiết", "Mức", "Từ lúc"], rows, rows.map((r) => (r[3] === "critical" ? "do" : "vang"))) : none("Không có cảnh báo nào đang bật."));
  main.push(card("3. Cảnh báo đang bật", R.alLv, R.alSay, c));
  // (d)
  const f = R.fresh.map(({ f: x, lv }) => [x.nhom, x.ten, badge(lv), x.luc ? `${when(x.luc)} (${ago(x.luc)})` : "chưa có lần thành công"]);
  const iot = a.iot;
  if (iot) f.push(["Trạm IoT", "bản tin mới nhất", badge(R.iotLv), `${when(iot.ban_tin_moi_nhat)} (${ago(iot.ban_tin_moi_nhat)}); poller gọi API thành công ${ago(iot.poller_thanh_cong_cuoi)}`]);
  main.push(card("4. Độ tươi của dữ liệu", R.frLv, R.frSay, [table(["Nhóm", "Tên", "Mức", "Cập nhật lần cuối"], f, f.map((r) => (r[2].className.includes("do") ? "do" : r[2].className.includes("vang") ? "vang" : ""))),
    none("Độ trễ CDC (slot) chưa đo được từ trang này; chỉ hiện trạng thái connector ở khối Cảnh báo.")]));
  // (e)
  const i = [];
  if (R.ram) i.push(el("p", "", `RAM máy chủ: còn trống ${R.ram.con_lai_mb} MB trên tổng ${R.ram.tong_mb} MB.`));
  i.push(R.cs.length ? table(["Container", "Trạng thái", "RAM đang dùng"], R.cs.map((x) => [x.ten, badge(x.lv, x.mot_lan ? "Tác vụ chạy một lần: " + x.chi_tiet : x.chi_tiet), el("span", "", null, [ramBar(x.ram_mb, x.gioi_han_mb), document.createTextNode(` ${Math.round(x.ram_mb)}${x.gioi_han_mb ? " / " + Math.round(x.gioi_han_mb) : ""} MB`)])]),
    R.cs.map((x) => (x.lv === "do" ? "do" : x.lv === "vang" ? "vang" : ""))) : none("Chưa có số liệu."));
  main.push(card("5. Hạ tầng (container, RAM)", R.infLv, R.infSay, i));
  const errs = Object.entries(R.loi);
  if (errs.length) main.push(card("Khối không đọc được", "vang", "Một số nguồn số liệu bị lỗi khi thu thập (phần còn lại vẫn đúng).", [table(["Khối", "Lý do"], errs)]));
  $("noi-dung").replaceChildren(...main);
}
