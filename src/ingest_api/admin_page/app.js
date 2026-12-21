// Cổng quản trị gateway. Dựng DOM bằng textContent (không innerHTML) nên tên đơn vị / nội dung nhật ký không chèn được mã.
const $ = (s) => document.querySelector(s);
const el = (tag, attrs = {}, ...kids) => {
  const n = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) k === "class" ? (n.className = v) : k.startsWith("on") ? n.addEventListener(k.slice(2), v) : n.setAttribute(k, v);
  for (const c of kids.flat()) if (c != null) n.append(c.nodeType ? c : document.createTextNode(String(c)));
  return n;
};
const api = (path, opt) => fetch("api/" + path, { cache: "no-store", ...opt }).then(async (r) => ({ code: r.status, body: await r.json().catch(() => ({})) }));
const post = (path, body) => api(path, { method: "POST", headers: { "Content-Type": "application/json", "X-Quan-Tri": "1" }, body: JSON.stringify(body) });
const the = (text, cls) => el("span", { class: "the " + cls }, text);
const table = (head, rows) => el("table", {}, el("tr", {}, head.map((h) => el("th", {}, h))), rows.map((r) => el("tr", {}, r.map((c) => el("td", {}, c)))));
const gio = (t) => (t ? t.replace("T", " ").slice(0, 16) : "—");
const so = (label, value) => el("span", { class: "the-so" }, el("b", {}, value), label);
const loi = (r) => el("p", { class: "loi" }, `Lỗi ${r.code}: ${r.body.reason || "không rõ"}`);

const STATUS = { complete: "xanh", staged: "xanh", quarantined: "vang", rejected: "vang", denied: "do", error: "do" };

async function donVi(box) {
  const r = await api("tong-quan");
  if (r.code !== 200) return box.append(loi(r));
  const d = r.body, ketQua = el("div");
  const nguon = el("select", { id: "nguon" }, d.nguon.map((s) => el("option", { value: s }, s)));
  const ten = el("input", { id: "ten", maxlength: "60", placeholder: "Tên đơn vị (vd Sở Y tế)" });
  box.append(el("h2", {}, "Đơn vị và mã kích hoạt"),
    so("mã đang hiệu lực", d.don_vi.filter((u) => !u.thu_hoi).length), so("lần bị từ chối trong 24 giờ", d.bi_tu_choi_24h),
    el("form", { onsubmit: async (e) => {
      e.preventDefault();
      const x = await post("ma/tao", { nguon: nguon.value, don_vi: ten.value });
      ketQua.replaceChildren(x.code === 201 ? el("div", { class: "ma" }, el("b", {}, `Đã cấp mã cho "${ten.value}" (id ${x.body.id}). `), x.body.luu_y, el("br"), el("code", {}, x.body.ma_kich_hoat)) : loi(x));
      if (x.code === 201) { ten.value = ""; refreshTable(); }
    } }, el("label", {}, "Nguồn (hợp đồng)", nguon), el("label", {}, "Đơn vị", ten), el("button", { class: "chinh" }, "Cấp mã mới")),
    ketQua);
  const bang = el("div"); box.append(bang);
  const refreshTable = async () => {
    const n = (await api("tong-quan")).body;
    bang.replaceChildren(table(["Id", "Nguồn", "Đơn vị", "Tạo", "Trạng thái", "24 giờ", "7 ngày (theo kết quả)", "Lần cuối", ""],
      n.don_vi.map((u) => [u.id, u.nguon, u.don_vi, gio(u.tao), u.thu_hoi ? the("thu hồi " + gio(u.thu_hoi), "xam") : the("hiệu lực", "xanh"), u["24_gio"],
        Object.entries(u["7_ngay"].trang_thai || {}).map(([k, v]) => the(`${k} ${v}`, STATUS[k] || "xam")).flatMap((x) => [x, " "]),
        gio(u["7_ngay"].cuoi) + (u["7_ngay"].file_cuoi ? ` (${u["7_ngay"].file_cuoi})` : ""),
        u.thu_hoi ? "" : el("button", { class: "nguy", onclick: async () => {
          if (!confirm(`Thu hồi mã ${u.id} của "${u.don_vi}"? Có hiệu lực ngay, đơn vị sẽ không gửi được file.`)) return;
          const x = await post("ma/thu-hoi", { id: u.id }); x.code === 200 ? refreshTable() : ketQua.replaceChildren(loi(x));
        } }, "Thu hồi")])));
  };
  refreshTable();
}

async function luuLuong(box) {
  const r = await api("luu-luong?gio=24");
  if (r.code !== 200) return box.append(loi(r));
  const d = r.body;
  box.append(el("h2", {}, "Lưu lượng qua gateway (24 giờ gần nhất)"));
  if (!d.co_nhat_ky) return box.append(el("p", {}, "Chưa có nhật ký (gateway chưa ghi file nhật ký, hoặc chưa có yêu cầu nào)."));
  box.append(so("yêu cầu", d.tong), so("bị hạn mức (429)", d.bi_han_muc_429), so("từ chối 401/403", d.bi_tu_choi_401_403), so("lỗi 5xx", d.loi_5xx),
    so("độ trễ p50 (ms)", d.do_tre_p50_ms), so("độ trễ p95 (ms)", d.do_tre_p95_ms),
    el("h3", {}, "Theo nhóm route"), table(["Route", "Yêu cầu"], Object.entries(d.theo_route).sort((a, b) => b[1] - a[1])),
    el("h3", {}, "Theo mã trạng thái"), table(["Mã", "Số lần"], Object.entries(d.ma_trang_thai)),
    el("h3", {}, "IP gọi nhiều nhất"), table(["IP", "Yêu cầu"], d.ip_nhieu_nhat),
    el("h3", {}, "Theo giờ"), table(["Giờ", "Yêu cầu", ""], (() => { const m = Math.max(1, ...d.theo_gio.map((x) => x[1])); return d.theo_gio.map(([h, n]) => [h.replace("T", " ") + "h", n, el("span", { class: "thanh", style: `width:${Math.round((300 * n) / m)}px` })]); })()));
}

async function hanMuc(box) {
  const r = await api("han-muc");
  if (r.code !== 200) return box.append(loi(r));
  const d = r.body;
  box.append(el("h2", {}, "Route và hạn mức (đọc từ cấu hình đang chạy, chỉ xem)"),
    el("p", { class: "nho" }, `Số kết nối đồng thời tối đa mỗi IP: ${d.ket_noi_toi_da_moi_ip ?? "?"}. Vượt hạn mức trả HTTP 429.`),
    table(["Đường dẫn", "Phương thức", "Mật khẩu", "Dịch vụ phía sau", "Body tối đa", "Hạn mức (vùng · tốc độ · burst)"],
      d.route.map((x) => [x.duong_dan, x.phuong_thuc, x.mat_khau ? the("luôn hỏi", "xanh") : the("theo cổng", "xam"), x.dich || "—", x.body_toi_da || "mặc định",
        x.han_muc.map((h) => `${h.vung} · ${h.toc_do || "?"} · ${h.burst}`).join("; ") || "—"])),
    el("h3", {}, "Vùng hạn mức"), table(["Vùng", "Khóa", "Tốc độ"], Object.entries(d.vung).map(([k, v]) => [k, v.khoa, v.toc_do])));
}

async function tinhTrang(box) {
  const r = await api("tinh-trang");
  if (r.code !== 200) return box.append(loi(r));
  const d = r.body;
  box.append(el("h2", {}, "Tình trạng các thành phần"), table(["Thành phần", "Kết quả"],
    d.thanh_phan.map((c) => [c.ten, c.ok ? the(`nối được (${c.ms} ms)`, "xanh") : the("không nối được " + (c.loi || ""), "do")])),
    so("GB ổ đĩa còn trống", d.o_dia_trong_gb), so("% ổ đĩa đã dùng", d.o_dia_dung_pct), so("file đang cách ly", d.file_cach_ly), so("file chờ đủ bộ", d.file_cho_du_bo),
    el("p", { class: "nho" }, d.ghi_chu));
}

const TABS = { "don-vi": donVi, "luu-luong": luuLuong, "han-muc": hanMuc, "tinh-trang": tinhTrang };
function show(name) {
  document.querySelectorAll("#tab button").forEach((b) => b.classList.toggle("on", b.dataset.tab === name));
  const box = $("#noi-dung"); box.replaceChildren(); TABS[name](box);
}
document.querySelectorAll("#tab button").forEach((b) => b.addEventListener("click", () => show(b.dataset.tab)));
show("don-vi");
