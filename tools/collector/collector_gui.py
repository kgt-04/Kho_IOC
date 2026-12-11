"""Giao diện tkinter của tool thu thập. Gửi chạy ở luồng nền, kết quả trả về luồng giao diện qua hàng đợi."""
import queue
import threading
import time
import tkinter as tk
from tkinter import filedialog, ttk

import collector_core as core

LABELS = {"complete": "NHẬN (đủ bộ)", "staged": "NHẬN (chờ đủ bộ)", "quarantined": "TỪ CHỐI (cách ly)",
          "rejected": "TỪ CHỐI", "thiếu bộ": "THIẾU BỘ", "ok": "OK", "error": "LỖI"}


class App:
    def __init__(self, root, config_path, state_path):
        self.root, self.config_path, self.state_path = root, config_path, state_path
        self.events, self.busy, self.next_scan = queue.Queue(), False, None
        cfg = core.read_json(config_path)
        root.title("IOC Lào Cai - Công cụ thu thập file")
        root.geometry("820x460")
        form = ttk.Frame(root, padding=8)
        form.pack(fill="x")
        form.columnconfigure(1, weight=1)
        self.vars = {}
        rows = [("url", "Địa chỉ cổng", "http://localhost:8090"), ("token", "Mã kích hoạt", ""),
                ("folder", "Thư mục gửi", ""), ("minutes", "Tự quét mỗi (phút, 0 = tắt)", "5"),
                ("ca", "File chứng chỉ (HTTPS riêng, nếu có)", "")]
        for i, (key, label, default) in enumerate(rows):
            ttk.Label(form, text=label).grid(row=i, column=0, sticky="w", padx=4, pady=2)
            self.vars[key] = tk.StringVar(value=str(cfg.get(key, default)))
            ttk.Entry(form, textvariable=self.vars[key], show="*" if key == "token" else "").grid(
                row=i, column=1, sticky="ew", pady=2)
        ttk.Button(form, text="Chọn...", command=self.choose).grid(row=2, column=2, padx=4)
        bar = ttk.Frame(root, padding=(8, 0))
        bar.pack(fill="x")
        ttk.Button(bar, text="Kiểm tra kết nối", command=lambda: self.run(False)).pack(side="left")
        ttk.Button(bar, text="Gửi ngay", command=lambda: self.run(True)).pack(side="left", padx=6)
        self.status = ttk.Label(bar, text="Sẵn sàng")
        self.status.pack(side="left", padx=8)
        self.table = ttk.Treeview(root, columns=("time", "file", "result", "reason"), show="headings")
        for col, text, width in (("time", "Giờ", 70), ("file", "File", 140), ("result", "Kết quả", 140),
                                 ("reason", "Lý do", 440)):
            self.table.heading(col, text=text)
            self.table.column(col, width=width, stretch=col == "reason")
        self.table.pack(fill="both", expand=True, padx=8, pady=8)
        self.schedule()
        self.tick()

    def choose(self):
        folder = filedialog.askdirectory()
        if folder:
            self.vars["folder"].set(folder)

    def config(self):
        return {k: v.get().strip() for k, v in self.vars.items()}

    def schedule(self):
        try:
            minutes = float(self.vars["minutes"].get())
        except ValueError:
            minutes = 0
        self.next_scan = time.time() + max(minutes, 1) * 60 if minutes > 0 else None

    def run(self, send):
        if self.busy:
            return
        cfg = self.config()
        if not cfg["url"] or not cfg["token"] or (send and not cfg["folder"]):
            self.add("-", "error", "hãy nhập địa chỉ cổng, mã kích hoạt và chọn thư mục")
            return
        try:
            core.write_json(self.config_path, cfg)
        except OSError as e:
            self.add("-", "error", f"không lưu được cấu hình: {e}")
        self.busy = True
        self.status.config(text="Đang xử lý...")
        self.schedule()
        threading.Thread(target=self.work, args=(cfg, send), daemon=True).start()

    def work(self, cfg, send):
        try:
            if send:
                rows = core.sync(cfg, self.state_path) or [("-", "ok", "không có file mới")]
            else:
                me = core.check(cfg)
                rows = [("-", "ok", f"kết nối tốt, nguồn '{me['source']}', bộ cần: {', '.join(me['required'])}")]
        except Exception as e:  # mọi lỗi phải hiện lên bảng, không làm treo giao diện
            rows = [("-", "error", str(e))]
        self.events.put(rows)

    def add(self, name, status, reason):
        self.table.insert("", 0, values=(time.strftime("%H:%M:%S"), name, LABELS.get(status, status), reason))
        for old in self.table.get_children()[500:]:
            self.table.delete(old)

    def tick(self):
        while not self.events.empty():
            for row in self.events.get():
                self.add(*row)
            self.busy = False
            self.status.config(text="Sẵn sàng")
        if self.next_scan and time.time() >= self.next_scan and not self.busy:
            cfg = self.config()
            if cfg["token"] and cfg["folder"]:
                self.run(True)
            else:
                self.schedule()
        self.root.after(500, self.tick)


def main(config_path, state_path):
    root = tk.Tk()
    App(root, config_path, state_path)
    root.mainloop()
