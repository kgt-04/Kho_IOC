// Dữ liệu + quy tắc màu. Màu: xanh / vang / do / xam. Mọi câu giải thích viết sẵn bằng tiếng Việt cho người không làm data.
const $ = (id) => document.getElementById(id);
const RANK = { xam: 0, xanh: 1, vang: 2, do: 3 };
const worst = (...ls) => ls.reduce((a, b) => (RANK[b] > RANK[a] ? b : a), "xam");
const MS = { phut: 60e3, gio: 3600e3 };

function ago(iso) {
  if (!iso) return "chưa có";
  const m = Math.max(0, Math.round((Date.now() - new Date(iso)) / MS.phut));
  if (m < 1) return "vừa xong";
  if (m < 90) return m + " phút trước";
  if (m < 48 * 60) return Math.round(m / 60) + " giờ trước";
  return Math.round(m / 1440) + " ngày trước";
}
function when(iso) {
  if (!iso) return "-";
  const d = new Date(iso), p = (n) => String(n).padStart(2, "0");
  return `${p(d.getDate())}/${p(d.getMonth() + 1)} ${p(d.getHours())}:${p(d.getMinutes())}`;
}
const ageH = (iso) => (iso ? (Date.now() - new Date(iso)) / MS.gio : Infinity);
const groupOf = (id) => /^(ingest_raw_|core_|mart_|iceberg_)/.test(id) ? "Pipeline dữ liệu"
  : /^(demo_|alert_drill)/.test(id) ? "Demo và thử nghiệm" : "Giám sát và nạp liên tục";

function dagLevel(d) {
  if (d.tam_dung) return ["xam", "Đang tạm dừng"];
  const demo = groupOf(d.dag) === "Demo và thử nghiệm";
  if (!d.lan_cuoi) return ["xam", d.dang_chay ? "Đang chạy lần đầu" : "Chưa chạy lần nào"];
  if (d.lan_cuoi === "failed" && d.lich === "@continuous" && d.dang_chay) return ["vang", "Một lần chạy trước bị lỗi nhưng DAG đã tự chạy lại và đang chạy"];
  if (d.lan_cuoi === "failed") return demo ? ["vang", "Lần chạy tay gần nhất lỗi (DAG demo, không ảnh hưởng số liệu)"] : ["do", "Lần chạy gần nhất BỊ LỖI, cần xem log trong Airflow"];
  if (d.qua_han_gio && ageH(d.ket_thuc) > d.qua_han_gio) return ["vang", "Lâu hơn lịch dự kiến chưa chạy xong lần nào"];
  return ["xanh", "Chạy tốt"];
}

function compute(a, h) {
  const R = { dag: [], loi: { ...(a.loi || {}), ...(h.loi || {}) } };
  // (a) DAG
  R.dag = (a.dags || []).map((d) => ({ d, lv: dagLevel(d) }));
  const real = R.dag.filter((x) => groupOf(x.d.dag) !== "Demo và thử nghiệm");
  R.dagLv = a.dags ? worst("xanh", ...real.map((x) => x.lv[0] === "xam" ? "xanh" : x.lv[0])) : "xam";
  R.dagSay = a.dags ? `${real.filter((x) => x.lv[0] === "do").length} DAG đang lỗi, ${real.filter((x) => x.d.dang_chay).length} đang chạy, ${real.length} DAG chính.` : "Chưa có số liệu Airflow.";
  // (b) kiểm tra chất lượng
  const t = a.kiem_tra, om = h.om;
  if (t) {
    const bad = t.fail + t.error;
    R.testLv = bad ? "do" : t.warn ? "vang" : ageH(t.ghi_luc) > 36 ? "vang" : "xanh";
    R.testSay = bad ? `${bad} phép kiểm tra không đạt: dữ liệu có thể sai.` : t.warn ? `${t.warn} phép kiểm tra ở mức cảnh báo (dữ liệu vẫn dùng được, nên xem).` : ageH(t.ghi_luc) > 36 ? "Kết quả kiểm tra đã quá 36 giờ chưa làm mới." : "Mọi phép kiểm tra đều đạt.";
  } else { R.testLv = "xam"; R.testSay = "Chưa đọc được nhật ký kiểm tra (Trino)."; }
  // (c) cảnh báo
  const al = a.canh_bao || [], con = (a.connect || []).filter((c) => c.trang_thai !== "RUNNING" || c.tac_vu.some((s) => s !== "RUNNING"));
  const inc = om ? om.su_co_mo : [];
  R.alLv = !a.canh_bao && !a.connect ? "xam" : al.some((x) => x.muc === "critical") || con.length ? "do" : al.length || inc.length ? "vang" : "xanh";
  R.alSay = R.alLv === "xam" ? "Chưa có số liệu cảnh báo." : R.alLv === "xanh" ? "Không có cảnh báo nào đang bật." : `${al.length} cảnh báo IoT/Connect, ${con.length} đường nạp CDC lỗi, ${inc.length} sự cố chất lượng chưa đóng.`;
  R.al = al; R.con = con; R.inc = inc;
  // (d) độ tươi
  R.fresh = (a.do_tuoi || []).map((f) => {
    const g = ageH(f.luc);
    return { f, lv: !f.luc ? "xam" : g > 2 * f.nguong_gio ? "do" : g > f.nguong_gio ? "vang" : "xanh" };
  });
  const iot = a.iot || {};
  R.iotLv = !a.iot ? "xam" : worst(ageH(iot.poller_thanh_cong_cuoi) > 1 ? "vang" : "xanh", ageH(iot.poller_thanh_cong_cuoi) > 3 ? "do" : "xanh", ageH(iot.ban_tin_moi_nhat) > 2 ? "do" : ageH(iot.ban_tin_moi_nhat) > 0.5 ? "vang" : "xanh");
  R.frLv = worst(R.iotLv, ...R.fresh.map((x) => x.lv));
  R.frSay = R.frLv === "xanh" ? "Dữ liệu được nạp và cập nhật đúng hạn." : R.frLv === "xam" ? "Chưa có số liệu." : "Có nguồn/mart lâu chưa được cập nhật (xem dòng vàng/đỏ).";
  // (e) hạ tầng
  const cs = h.container || [], ram = h.ram;
  const csLv = (c) => c.mot_lan ? (c.trang_thai === "running" || /\(0\)/.test(c.chi_tiet) ? "xam" : "vang") : c.trang_thai === "running" && !/unhealthy/.test(c.chi_tiet) ? "xanh" : "do";
  cs.forEach((c) => (c.lv = csLv(c)));
  const down = cs.filter((c) => c.lv === "do");
  const high = cs.filter((c) => c.gioi_han_mb && c.ram_mb / c.gioi_han_mb > 0.9);
  const hostOld = ageH(h.tao_luc) > 6 ? "do" : ageH(h.tao_luc) > 0.5 ? "vang" : "xanh";
  R.infLv = !h.container ? "xam" : down.length ? "do" : worst(high.length || (ram && ram.con_lai_mb < 500) ? "vang" : "xanh", hostOld);
  R.infSay = !h.container ? "Chưa có số liệu máy chủ (cần chạy om-export-host-status.py)." : down.length ? `${down.length} container không chạy hoặc không khỏe: ${down.map((c) => c.ten).join(", ")}.` : hostOld !== "xanh" ? "Số liệu máy chủ đã cũ (chưa được cập nhật lại)." : high.length || (ram && ram.con_lai_mb < 500) ? "RAM sắp hết ở một số nơi." : "Mọi container đang chạy.";
  R.cs = cs; R.ram = ram; R.om = om;
  R.all = worst(R.dagLv, R.testLv, R.alLv, R.frLv, R.infLv);
  R.freshAll = ageH(a.tao_luc) > 0.25;
  return R;
}

async function load(name) {
  try { const r = await fetch(name, { cache: "no-store" }); return r.ok ? await r.json() : {}; } catch (e) { return {}; }
}
async function tick() {
  const [a, h] = await Promise.all([load("trang-thai.json"), load("may-chu.json")]);
  render(compute(a, h), a, h);
}
tick(); setInterval(tick, 30000);
