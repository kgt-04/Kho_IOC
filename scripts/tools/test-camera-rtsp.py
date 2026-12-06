#!/usr/bin/env python3
"""Kiểm tra kết nối RTSP từng camera, TUẦN TỰ, từng bước (không in mật khẩu).

Mỗi camera: [1] DNS  [2] TCP connect  [3] RTSP OPTIONS (không cần mật khẩu)  [4] DESCRIBE có xác thực (Digest/Basic) -> codec trong SDP.
Chỉ dùng 1 kết nối tại một thời điểm, đóng ngay sau mỗi bước, nghỉ --gap giây giữa các camera để không chiếm phiên của camera.

Chạy:  python3 scripts/tools/test-camera-rtsp.py [--only kt1,cl1] [--gap 30] [--timeout 15] [--path /]
Đọc biến CAM_* từ .env (không bao giờ in mật khẩu).
"""
import argparse, base64, hashlib, os, re, socket, sys, time
from urllib.parse import unquote

CAMERAS = ["kt1", "kt2", "kt3", "kt4", "cl1", "cl2"]


def load_env(path=".env"):
    env = {}
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                env[k.strip()] = v.strip().strip('"').strip("'")
    return env


def _read_response(s, t0):
    buf, first = b"", None
    while b"\r\n\r\n" not in buf:
        chunk = s.recv(4096)
        if not chunk:
            break
        first = first if first is not None else time.time() - t0
        buf += chunk
    head, _, rest = buf.partition(b"\r\n\r\n")
    lines = head.decode(errors="replace").split("\r\n")
    hdr = {l.split(":", 1)[0].strip().lower(): l.split(":", 1)[1].strip() for l in lines[1:] if ":" in l}
    need = int(hdr.get("content-length", "0"))
    while len(rest) < need:
        chunk = s.recv(4096)
        if not chunk:
            break
        rest += chunk
    return lines[0], hdr, rest.decode(errors="replace"), first


def rtsp_request(host, port, method, url, headers, timeout, auth=None):
    """Gửi 1 yêu cầu RTSP; trả (status_line, headers, body, giây tới byte đầu).
    auth=(user, pw): nếu bị 401 thì gửi lại CÙNG KẾT NỐI kèm Digest/Basic (camera gắn nonce với kết nối)."""
    t0 = time.time()
    s = socket.create_connection((host, port), timeout=timeout)
    s.settimeout(timeout)
    try:
        def send(cseq, extra):
            req = f"{method} {url} RTSP/1.0\r\nCSeq: {cseq}\r\nUser-Agent: cam-test\r\n"
            req += "".join(f"{k}: {v}\r\n" for k, v in {**headers, **extra}.items()) + "\r\n"
            s.sendall(req.encode())
            return _read_response(s, time.time())
        st, hdr, body, first = send(1, {})
        if auth and st.split(" ")[1] == "401" and "www-authenticate" in hdr:
            st, hdr, body, first = send(2, {"Authorization": auth_header(hdr["www-authenticate"], auth[0], auth[1], method, url)})
        return st, hdr, body, first
    finally:
        s.close()


def auth_header(www, user, pw, method, url):
    if www.lower().startswith("basic"):
        return "Basic " + base64.b64encode(f"{user}:{pw}".encode()).decode()
    p = dict(re.findall(r'(\w+)="?([^",]+)"?', www))
    ha1 = hashlib.md5(f"{user}:{p['realm']}:{pw}".encode()).hexdigest()
    ha2 = hashlib.md5(f"{method}:{url}".encode()).hexdigest()
    resp = hashlib.md5(f"{ha1}:{p['nonce']}:{ha2}".encode()).hexdigest()
    return f'Digest username="{user}", realm="{p["realm"]}", nonce="{p["nonce"]}", uri="{url}", response="{resp}"'


def test_camera(name, hostport, user, pw, path, timeout):
    host, port = hostport.rsplit(":", 1)
    port = int(port)
    res = {"cam": name, "dns": "-", "tcp": "-", "options": "-", "describe": "-", "codec": "-", "verdict": "?"}
    try:
        res["dns"] = socket.gethostbyname(host)
    except OSError as e:
        res.update(dns=f"LỖI {e}", verdict="DNS_LỖI")
        return res
    t0 = time.time()
    try:
        socket.create_connection((host, port), timeout=timeout).close()
        res["tcp"] = f"OK {time.time()-t0:.2f}s"
    except OSError as e:
        res.update(tcp=f"LỖI {type(e).__name__}", verdict="CỔNG_ĐÓNG/BỊ_CHẶN")
        return res
    url = f"rtsp://{host}:{port}{path}"
    try:
        st, hdr, _, first = rtsp_request(host, port, "OPTIONS", url, {}, timeout)
        res["options"] = f"{st.split(' ',1)[-1]} sau {first:.2f}s"
    except (OSError, socket.timeout) as e:
        res.update(options=f"KHÔNG TRẢ LỜI ({type(e).__name__}, >{timeout}s)", verdict="TCP_MỞ_NHƯNG_RTSP_IM (giới hạn phiên/chặn IP/NVR treo)")
        return res
    try:
        st, hdr, body, first = rtsp_request(host, port, "DESCRIBE", url, {"Accept": "application/sdp"}, timeout, auth=(user, pw))
        code = st.split(" ")[1]
        res["describe"] = f"{st.split(' ',1)[-1]} sau {first:.2f}s"
        if code == "200":
            codecs = sorted(set(re.findall(r"a=rtpmap:\d+ ([\w\-]+)/", body)))
            res["codec"] = ",".join(codecs) or "?"
            res["verdict"] = "OK_KÉO_ĐƯỢC"
        elif code == "401":
            res["verdict"] = "SAI_TÀI_KHOẢN/MẬT_KHẨU (hoặc tài khoản bị khóa tạm)"
        elif code == "404":
            res["verdict"] = "SAI_ĐƯỜNG_DẪN_LUỒNG (thử --path /Streaming/Channels/101 hoặc /cam/realmonitor?channel=1&subtype=0)"
        else:
            res["verdict"] = f"RTSP_{code}"
    except (OSError, socket.timeout) as e:
        res.update(describe=f"KHÔNG TRẢ LỜI ({type(e).__name__})", verdict="DESCRIBE_TIMEOUT")
    return res


def egress_ip():
    """IP công cộng đi ra (chỉ gửi 1 GET trơn, không kèm thông tin dự án)."""
    try:
        s = socket.create_connection(("api.ipify.org", 80), timeout=6)
        s.sendall(b"GET / HTTP/1.0\r\nHost: api.ipify.org\r\n\r\n")
        return s.recv(512).decode(errors="replace").split("\r\n\r\n")[-1].strip()
    except OSError:
        return "không lấy được"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default=",".join(CAMERAS))
    ap.add_argument("--gap", type=int, default=30, help="giây nghỉ giữa các camera")
    ap.add_argument("--timeout", type=int, default=15)
    ap.add_argument("--path", default="", help="đường dẫn luồng sau host:port (mặc định rỗng, giống MediaMTX)")
    ap.add_argument("--env", default=".env")
    a = ap.parse_args()
    env = load_env(a.env)
    user, pw = env.get("CAM_LAOCAI_USER", ""), unquote(env.get("CAM_LAOCAI_PASS_URLENC", ""))
    todo = [c.strip() for c in a.only.split(",") if c.strip()]
    print("=== BẰNG CHỨNG KIỂM TRA KẾT NỐI RTSP CAMERA ===")
    print(f"Thời điểm : {time.strftime('%Y-%m-%d %H:%M:%S %z')}")
    print(f"IP công cộng máy kiểm tra: {egress_ip()}")
    print(f"Cách làm  : mỗi camera 1 kết nối, nghỉ {a.gap}s, timeout {a.timeout}s; gửi RTSP 'OPTIONS rtsp://<host>:<cổng>{a.path} RTSP/1.0' (không cần mật khẩu), rồi DESCRIBE có xác thực")
    print("Mật khẩu  : không in ra\n", flush=True)
    results = []
    for i, cam in enumerate(todo):
        hp = env.get(f"CAM_{cam.upper()}_RTSP_HOSTPORT", "")
        if not hp:
            print(f"{cam}: thiếu CAM_{cam.upper()}_RTSP_HOSTPORT trong .env"); continue
        r = test_camera(cam, hp, user, pw, a.path, a.timeout)
        r["target"] = hp
        results.append(r)
        print(f"{time.strftime('%H:%M:%S')} {r['cam']:4} dns={r['dns']:<16} tcp={r['tcp']:<10} OPTIONS={r['options']:<34} DESCRIBE={r['describe']:<26} codec={r['codec']:<12} => {r['verdict']}", flush=True)
        if i < len(todo) - 1:
            time.sleep(a.gap)
    ok = sum(r["verdict"] == "OK_KÉO_ĐƯỢC" for r in results)
    print(f"\n=== TÓM TẮT: {ok}/{len(results)} camera kéo được luồng ===")
    for r in results:
        print(f"- {r['cam']} ({r.get('target','')}): TCP {r['tcp']}; OPTIONS {r['options']}; => {r['verdict']}")


if __name__ == "__main__":
    sys.exit(main())
