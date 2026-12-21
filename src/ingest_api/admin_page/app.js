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


const KIND = { unchanged: ["không đổi", "xam"], changed: ["có thay đổi", "xanh"], baseline: ["nạp nền", "xanh"], content_same: ["đổi dấu vân tay, nội dung giữ nguyên", "xam"],
  table_new: ["bảng mới", "vang"], table_dropped: ["bảng bị bỏ", "vang"], structure_changed: ["đổi cấu trúc", "vang"], db_missing: ["mất CSDL", "do"], db_resolved: ["nhận diện CSDL", "xam"],
  token_expired: ["token hết hạn", "do"], error: ["lỗi", "do"], export: ["xuất lại bản API", "xam"], run_end: ["kết thúc lần chạy", "xam"] };
const gioVN = (ts) => (ts ? new Date(ts * 1000).toLocaleString("vi-VN", { hour12: false }) : "—");

async function dongBo(box) {
  const r = await api("dong-bo");
  if (r.code !== 200) return box.append(loi(r));
  const d = r.body, t = d.token, hide = el("input", { type: "checkbox", checked: "checked" });
  const tokenBox = el("textarea", { rows: "3", placeholder: "Dán token mới (JWT) lấy từ localStorage của trang analytics", style: "width:100%;font-family:monospace;font-size:12px" });
  const refresh = el("input", { placeholder: "Refresh token (không bắt buộc, để tự làm mới)", style: "min-width:300px" }), user = el("input", { placeholder: "Tên đăng nhập (đi kèm refresh token)" });
  const ketQua = el("div"), bangSk = el("div");
  const tokenThe = !t.co_token ? the("chưa có token", "do") : t.con_lai_gio == null || t.con_lai_gio <= 0 ? the("token hết hạn", "do") : the(`còn ${t.con_lai_gio} giờ`, t.con_lai_gio < 6 ? "vang" : "xanh");
  box.append(el("h2", {}, "Đồng bộ dữ liệu từ analytics.laocai.gov.vn"),
    el("p", { class: "nho" }, "Công cụ tự kiểm tra theo lịch (mỗi 2 giờ, kiểm tải đầy đủ lúc 02:00). Không đổi thì chỉ ghi nhật ký; có đổi mới tải bảng đó và chỉ ghi phần thay đổi."),
    el("h3", {}, "Token truy cập trang ", tokenThe, t.co_refresh ? the("có refresh token", "xanh") : null, t.luu_luc ? el("span", { class: "nho" }, ` — lưu ${gioVN(t.luu_luc)} bởi ${t.nguoi_luu || "?"}`) : null),
    el("form", { onsubmit: async (e) => {
      e.preventDefault();
      const x = await post("dong-bo/token", { token: tokenBox.value, refresh_token: refresh.value, username: user.value });
      ketQua.replaceChildren(x.code === 200 ? el("p", {}, the("đã lưu", "xanh"), ` token còn ${x.body.con_lai_gio} giờ. Lần kiểm tới sẽ dùng token này.`) : loi(x));
      if (x.code === 200) { tokenBox.value = ""; refresh.value = ""; }
    }, style: "display:block" }, tokenBox, el("div", { style: "display:flex;gap:8px;margin-top:6px" }, refresh, user, el("button", { class: "chinh" }, "Lưu token"))), ketQua,
    el("h3", {}, "Bộ dữ liệu đang phục vụ qua API"), table(["Bộ", "Phiên bản", "Bảng", "Dòng", "Cập nhật"], d.bo_du_lieu.map((b) => [b.ten, b.phien_ban, b.so_bang, b.so_dong, gioVN(b.cap_nhat)])),
    el("p", { class: "nho" }, "Bên ngoài lấy qua /data/v1/<bộ>/manifest, /tables/<bảng>, /changes?since=<phiên bản>; cấp mã ở tab Đơn vị và mã (nguồn api:<bộ>)."),
    el("h3", {}, "24 giờ qua: ", Object.entries(d.tom_tat_24h).filter(([k]) => KIND[k] && k !== "run_end").map(([k, v]) => [the(`${KIND[k][0]} ${v}`, KIND[k][1]), " "])),
    el("h3", {}, "Từng bảng"), table(["CSDL", "Bảng", "Dòng", "Kiểm lần cuối", "Đổi lần cuối", "Không đổi liên tiếp", "Số lần đổi", "Giờ trung bình giữa 2 lần đổi"],
      d.bang.map((b) => [b.csdl, b.bang, b.dong, gioVN(b.kiem_cuoi), b.doi_cuoi ? gioVN(b.doi_cuoi) : "chưa đổi từ khi theo dõi", b.khong_doi_lien_tiep, b.so_lan_doi, b.gio_giua_2_lan_doi ?? "chưa đủ dữ liệu"])),
    el("h3", {}, "Các lần chạy gần nhất"), table(["Bắt đầu", "Chế độ", "Kết quả", "Bảng đổi", "Ghi chú"],
      d.lan_chay.map((x) => [gioVN(x.started), x.mode, the(x.status, x.status === "ok" ? "xanh" : "do"), x.changes, x.note || ""])),
    el("h3", {}, "Nhật ký ", el("label", { class: "nho", style: "display:inline;margin-left:10px" }, hide, " ẩn dòng 'không đổi'")), bangSk);
  const ve = () => bangSk.replaceChildren(table(["Giờ", "CSDL", "Bảng", "Loại", "Nội dung"], d.su_kien.filter((e) => !hide.checked || e.kind !== "unchanged")
    .map((e) => [gioVN(e.ts), e.db_key, e.tbl, the(...(KIND[e.kind] || [e.kind, "xam"])), e.msg])));
  hide.addEventListener("change", ve); ve();
}

const TABS = { "don-vi": donVi, "luu-luong": luuLuong, "han-muc": hanMuc, "tinh-trang": tinhTrang, "dong-bo": dongBo };
function show(name) {
  document.querySelectorAll("#tab button").forEach((b) => b.classList.toggle("on", b.dataset.tab === name));
  const box = $("#noi-dung"); box.replaceChildren(); TABS[name](box);
}
document.querySelectorAll("#tab button").forEach((b) => b.addEventListener("click", () => show(b.dataset.tab)));
show("don-vi");
