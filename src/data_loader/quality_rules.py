"""Quy tắc chất lượng dữ liệu cho file nguồn ngoài: TRÙNG, THIẾU, LỆCH MÃ. Hàm thuần, không phụ thuộc Trino (test offline được).

Khai báo trong hợp đồng data/contracts/<nguồn>.yml, theo từng thực thể (xem data/contracts/_mau-hop-dong.yml.mau):

    provider: {code: SKHCN, name: Sở Khoa học và Công nghệ}      # đơn vị cung cấp mặc định (cấp nguồn)
    entities:
      forms:
        key: [form_code]                                          # trùng: cùng khóa xuất hiện > 1 dòng
        unit: {code: department_code, name: department_name}      # cột nào của file cho biết đơn vị (không có thì dùng provider)
        reference:                                                # lệch mã: giá trị phải có trong danh mục data/reference/<tên>.csv
          department_code: don_vi                                 #   dạng ngắn (cảnh báo)
          period_type: {list: ky_bao_cao, severity: reject}       #   dạng đầy đủ (reject = từ chối cả file)
        completeness: {period_type: 0.95}                         # thiếu: tỷ lệ ô có giá trị của cột tối thiểu
        min_rows: 1                                               # thiếu: file không được rỗng/ít dòng hơn mức này
        severity: {trung_khoa: reject}                            # ghi đè mức độ mặc định theo quy tắc

Mức độ: `warn` = vẫn nạp file, ghi lỗi để báo lại đơn vị; `reject` = từ chối cả file (raw giữ nguyên bản cũ).
Mặc định: trung_khoa=warn, lech_ma=warn, thieu_ty_le=warn, it_dong=reject. Lỗi hợp đồng cột (thiếu cột, sai kiểu, ô bắt buộc rỗng) luôn reject.
"""
import csv
import os
import re

RULES = {
    "thieu_cot": "Thiếu cột bắt buộc",
    "thieu_bat_buoc": "Ô bắt buộc bị rỗng",
    "sai_kieu": "Sai kiểu dữ liệu",
    "trung_khoa": "Trùng khóa (cùng khóa nhiều dòng)",
    "lech_ma": "Lệch mã (không có trong danh mục chuẩn)",
    "thieu_ty_le": "Thiếu dữ liệu (tỷ lệ ô có giá trị dưới ngưỡng)",
    "it_dong": "File có quá ít dòng",
    "thieu_file": "Không nộp file",
    "sai_hop_dong": "File không đọc được / sai cấu trúc",
    "db_trung": "Trùng dữ liệu (nguồn DB)",
    "db_thieu": "Thiếu dữ liệu (nguồn DB)",
    "db_lech_ma": "Lệch mã / không khớp danh mục (nguồn DB)",
}
HARD = {"thieu_cot", "thieu_bat_buoc", "sai_kieu", "thieu_file", "sai_hop_dong"}   # luôn reject
DEFAULT_SEVERITY = {"trung_khoa": "warn", "lech_ma": "warn", "thieu_ty_le": "warn", "it_dong": "reject"}
GUIDE = {
    "thieu_cot": "Bổ sung cột còn thiếu đúng tên theo hợp đồng dữ liệu rồi gửi lại file.",
    "thieu_bat_buoc": "Điền giá trị cho ô bắt buộc ở dòng được nêu rồi gửi lại file.",
    "sai_kieu": "Sửa giá trị cho đúng kiểu (số, ngày yyyy-mm-dd, ...) ở dòng được nêu.",
    "trung_khoa": "Mỗi khóa chỉ được xuất hiện một dòng: xóa dòng thừa hoặc sửa khóa cho đúng.",
    "lech_ma": "Dùng đúng mã trong danh mục chuẩn (xem file danh mục kèm theo) hoặc đề nghị bổ sung mã mới vào danh mục.",
    "thieu_ty_le": "Bổ sung dữ liệu cho cột được nêu; nếu không có dữ liệu thì xác nhận lại với đơn vị tiếp nhận.",
    "it_dong": "Kiểm tra file đã đủ dữ liệu của kỳ báo cáo chưa rồi gửi lại.",
    "thieu_file": "Gửi file còn thiếu theo hợp đồng dữ liệu.",
    "sai_hop_dong": "Kiểm tra định dạng file (CSV UTF-8 hoặc XLSX), hàng tiêu đề ở dòng đầu, rồi gửi lại.",
    "db_trung": "Xóa hoặc gộp bản ghi trùng ở hệ thống nguồn, giữ một bản ghi cho mỗi khóa.",
    "db_thieu": "Bổ sung trường còn thiếu ở hệ thống nguồn (cột Mô tả nêu trường nào).",
    "db_lech_ma": "Sửa mã cho đúng danh mục chuẩn ở hệ thống nguồn, hoặc bổ sung mã vào danh mục.",
}
CAP_PER_RULE = int(os.environ.get("DQ_CAP_PER_RULE", "2000"))   # tối đa số dòng lỗi lưu mỗi quy tắc/thực thể; phần dư gom thành 1 dòng tổng kết


def load_reference(ref_dir: str, name: str) -> dict:
    """Danh mục chuẩn data/reference/<name>.csv (cột `ma`, tuỳ chọn `ten`) -> {mã chuẩn hóa: tên}."""
    path = os.path.join(ref_dir, f"{name}.csv")
    if not os.path.exists(path):
        raise FileNotFoundError(f"không thấy danh mục chuẩn {path}")
    with open(path, newline="", encoding="utf-8-sig") as f:
        rd = csv.DictReader(f)
        if not rd.fieldnames or "ma" not in rd.fieldnames:
            raise ValueError(f"danh mục {path} phải có cột 'ma'")
        return {norm_code(r["ma"]): (r.get("ten") or "").strip() for r in rd if (r["ma"] or "").strip()}


def norm_code(v) -> str:
    """So khớp mã không phân biệt hoa/thường, bỏ khoảng trắng thừa."""
    return re.sub(r"\s+", " ", str(v).strip()).upper()


def _ref_spec(v):
    if isinstance(v, str):
        return {"list": v, "severity": None}
    return {"list": v.get("list"), "entity": v.get("entity"), "column": v.get("column"), "severity": v.get("severity")}


def _unit(spec, provider, idx, row):
    u = spec.get("unit") or {}
    code = row[idx[u["code"]]] if u.get("code") in idx else ""
    name = row[idx[u["name"]]] if u.get("name") in idx else ""
    return (code or provider.get("code", ""), name or (provider.get("name", "") if not code else ""))


def check(entity: str, columns: list, rows: list, spec: dict, ref_dir: str, provider: dict | None = None, peers=None) -> list[dict]:
    """Kiểm tra các quy tắc mềm. Trả danh sách lỗi {line_no, rule, severity, column, value, detail, unit_code, unit_name}.

    `peers(tên thực thể) -> (cột, dòng) | None` cho phép đối chiếu mã giữa các file của cùng nguồn (reference: {entity:, column:})."""
    provider = provider or {}
    idx = {c: i for i, c in enumerate(columns)}
    sev_over = spec.get("severity") or {}

    def sev(rule):
        return sev_over.get(rule) or DEFAULT_SEVERITY.get(rule, "warn")

    out = []

    def add(rule, line, col, val, detail, row=None, severity=None):
        code, name = _unit(spec, provider, idx, row) if row is not None else (provider.get("code", ""), provider.get("name", ""))
        out.append({"line_no": line, "rule": rule, "severity": severity or sev(rule), "column": col, "value": val,
                    "detail": detail, "unit_code": code, "unit_name": name})

    min_rows = spec.get("min_rows")
    if min_rows is not None and len(rows) < int(min_rows):
        add("it_dong", 1, "", str(len(rows)), f"file có {len(rows)} dòng dữ liệu, cần tối thiểu {min_rows}")

    key = spec.get("key") or []
    if key:
        absent = [k for k in key if k not in idx]
        if absent:
            add("thieu_cot", 1, ",".join(absent), "", f"cột khóa {absent} không có trong file", severity="reject")
        else:
            seen = {}
            for r, row in enumerate(rows):
                k = tuple(norm_code(row[idx[c]]) for c in key)
                if any(k):
                    seen.setdefault(k, []).append(r)
            for k, rs in seen.items():
                if len(rs) > 1:
                    for r in rs[1:]:
                        first = rs[0] + 2
                        add("trung_khoa", r + 2, ",".join(key), " | ".join(rows[r][idx[c]] for c in key),
                            f"khóa ({', '.join(key)}) trùng với dòng {first}", row=rows[r])

    for col, rspec in (spec.get("reference") or {}).items():
        rs = _ref_spec(rspec)
        if col not in idx:
            add("thieu_cot", 1, col, "", f"cột '{col}' cần đối chiếu mã nhưng không có trong file", severity="reject")
            continue
        if rs.get("entity"):   # đối chiếu với cột của file khác trong cùng nguồn
            peer = peers(rs["entity"]) if peers else None
            if peer is None or rs["column"] not in peer[0]:
                continue   # file đối chiếu không có/không đọc được: lỗi đó đã được báo ở thực thể kia
            pi = peer[0].index(rs["column"])
            refs, label = {norm_code(x[pi]) for x in peer[1] if x[pi] != ""}, f"{rs['entity']}.{rs['column']}"
        else:
            refs, label = load_reference(ref_dir, rs["list"]), f"danh mục '{rs['list']}'"
        for r, row in enumerate(rows):
            v = row[idx[col]]
            if v != "" and norm_code(v) not in refs:
                add("lech_ma", r + 2, col, v, f"mã '{v}' không có trong {label}", row=row, severity=rs["severity"])

    for col, min_ratio in (spec.get("completeness") or {}).items():
        if col not in idx or not rows:
            continue
        filled = sum(1 for row in rows if row[idx[col]] != "")
        ratio = filled / len(rows)
        if ratio < float(min_ratio):
            add("thieu_ty_le", 1, col, f"{ratio:.1%}", f"cột '{col}' chỉ có giá trị ở {filled}/{len(rows)} dòng ({ratio:.1%}), ngưỡng tối thiểu {float(min_ratio):.0%}")
    return cap(out)


def cap(violations: list[dict]) -> list[dict]:
    """Giới hạn số dòng lỗi lưu cho mỗi quy tắc; phần dư gom thành 1 dòng tổng kết (không mất thông tin về quy mô)."""
    kept, count = [], {}
    for v in violations:
        k = (v["rule"], v.get("unit_code", ""))
        count[k] = count.get(k, 0) + 1
        if count[k] <= CAP_PER_RULE:
            kept.append(v)
    for (rule, unit), n in count.items():
        if n > CAP_PER_RULE:
            kept.append({"line_no": 0, "rule": rule, "severity": "warn", "column": "", "value": str(n),
                         "detail": f"còn {n - CAP_PER_RULE} lỗi cùng loại không liệt kê (tổng {n})", "unit_code": unit, "unit_name": ""})
    return kept


def with_units(found: list[dict], columns: list, rows: list, spec: dict, provider: dict | None = None) -> list[dict]:
    """Gán đơn vị và mức độ cho lỗi hợp đồng (validate_detailed): luôn reject; đơn vị lấy từ dòng lỗi nếu có."""
    provider = provider or {}
    idx = {c: i for i, c in enumerate(columns)}
    out = []
    for f in found:
        row = rows[f["row"]] if f.get("row") is not None else None
        code, name = _unit(spec, provider, idx, row) if row is not None else (provider.get("code", ""), provider.get("name", ""))
        out.append({"line_no": f["line_no"], "rule": f["rule"], "severity": "reject", "column": f["column"], "value": f["value"],
                    "detail": f["detail"], "unit_code": code, "unit_name": name})
    return cap(out)
