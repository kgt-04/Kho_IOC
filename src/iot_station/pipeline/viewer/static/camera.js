// Camera trực tiếp: trình phát riêng (<video> + hls.js đóng gói sẵn ở libs/), khu phát chính 16:9 phóng to/toàn màn hình,
// danh sách TẤT CẢ camera (trạng thái lấy từ /api/cameras -> API MediaMTX). Danh sách camera: static/cameras.json (thêm camera = thêm 1 dòng + path ở MediaMTX).
// Chế độ lưới snapshot: HOÃN (MediaMTX không có snapshot; không phát đồng thời nhiều luồng 2560x1440 H.265 trên trình duyệt).
(function () {
  var stage = document.getElementById("cam-stage");
  if (!stage) return;
  var video = document.getElementById("cam-video");
  var overlay = document.getElementById("cam-overlay");
  var title = document.getElementById("cam-title");
  var listEl = document.getElementById("cam-list");
  var note = document.getElementById("cam-note");
  var btnFs = document.getElementById("cam-fs"), btnMute = document.getElementById("cam-mute");
  var btnReload = document.getElementById("cam-reload"), btnCheck = document.getElementById("cam-check");
  var HLS_BASE = location.protocol + "//" + location.hostname + ":8888";
  var LABEL = { online: "ONLINE", idle: "SẴN SÀNG", offline: "OFFLINE", pending: "CHỜ IP", unknown: "?" };
  var cams = [], current = null, hls = null, failed = {};

  // H.265: hls.js (MSE) hoặc HLS gốc (Safari). Kiểm tra trước để báo rõ thay vì hình đen.
  var HEVC_MIME = 'video/mp4; codecs="hvc1.1.6.L150.B0"';
  var mseHevc = !!(window.MediaSource && MediaSource.isTypeSupported && MediaSource.isTypeSupported(HEVC_MIME));
  var nativeHls = !!video.canPlayType("application/vnd.apple.mpegurl");
  var canHevc = (window.Hls && Hls.isSupported() && mseHevc) || nativeHls;

  function say(msg) { overlay.textContent = msg || ""; overlay.hidden = !msg; }
  function stop() {
    if (hls) { hls.destroy(); hls = null; }
    video.removeAttribute("src"); video.load();
  }

  function play(path) {
    var cam = cams.filter(function (c) { return c.path === path; })[0];
    if (!cam) return;
    current = path; stop(); render();
    title.textContent = cam.name + " — " + cam.site;
    if (cam.status === "pending") { say("Camera " + cam.name + " chưa có địa chỉ IP (" + (cam.note || "chờ IP") + ")."); return; }
    if (!canHevc) {
      say("Trình duyệt này không giải mã được H.265 (HEVC) qua trình phát web. Hãy dùng Microsoft Edge (Windows, bật tiện ích HEVC) hoặc Safari; " +
          "hoặc cấu hình luồng phụ H.264 trên camera.");
      note.textContent = "H.265 chưa hỗ trợ: MSE hevc = " + mseHevc + ", HLS gốc = " + nativeHls + ".";
      return;
    }
    say("Đang kết nối " + cam.name + "…");
    var url = HLS_BASE + "/" + path + "/index.m3u8";
    video.onplaying = function () { say(""); delete failed[path]; render(); };
    if (window.Hls && Hls.isSupported() && mseHevc) {
      hls = new Hls({ lowLatencyMode: true, maxLiveSyncPlaybackRate: 1.2 });
      hls.on(Hls.Events.ERROR, function (_e, d) {
        if (!d.fatal) return;
        failed[path] = true; say("Không phát được " + cam.name + " (" + d.details + "). Bấm “Tải lại” để thử lại."); render();
        stop();
      });
      hls.loadSource(url); hls.attachMedia(video);
    } else {
      video.src = url;
      video.onerror = function () { failed[path] = true; say("Không phát được " + cam.name + ". Bấm “Tải lại”."); render(); };
    }
    var p = video.play(); if (p && p.catch) p.catch(function () {});
  }

  function render() {
    listEl.innerHTML = "";
    cams.forEach(function (c) {
      var st = failed[c.path] ? "offline" : c.status;
      var b = document.createElement("button");
      b.type = "button"; b.className = "cam-item st-" + st + (c.path === current ? " sel" : "");
      b.dataset.path = c.path; b.disabled = c.status === "pending";
      var v = c.video ? c.video.codec + " " + c.video.width + "×" + c.video.height : "";
      b.innerHTML = '<span class="cam-name"></span><span class="cam-site muted"></span><span class="cam-st"></span>';
      b.children[0].textContent = c.name; b.children[1].textContent = c.site + (v ? " · " + v : "");
      b.children[2].textContent = LABEL[st] || st;
      b.addEventListener("click", function () { play(c.path); });
      listEl.appendChild(b);
    });
  }

  function load(probe) {
    return fetch("/api/cameras" + (probe ? "?probe=1" : ""), { cache: "no-store" }).then(function (r) { return r.json(); }).then(function (d) {
      cams = d.cameras; render();
      if (!d.mediamtx_ok) note.textContent = "Không gọi được MediaMTX (dịch vụ camera chưa chạy?).";
      else if (!current) note.textContent = "SẴN SÀNG = camera đã khai báo, chỉ kéo luồng khi có người xem. Bấm một camera để xem.";
    }).catch(function () { note.textContent = "Không tải được danh sách camera."; });
  }

  btnFs.addEventListener("click", function () {
    if (document.fullscreenElement) document.exitFullscreen();
    else if (stage.requestFullscreen) stage.requestFullscreen();
    else if (video.webkitEnterFullscreen) video.webkitEnterFullscreen();
  });
  btnMute.addEventListener("click", function () { video.muted = !video.muted; btnMute.textContent = video.muted ? "Bật tiếng" : "Tắt tiếng"; });
  btnReload.addEventListener("click", function () { if (current) { delete failed[current]; play(current); } });
  btnCheck.addEventListener("click", function () {
    btnCheck.disabled = true; note.textContent = "Đang kiểm tra kết nối các camera (tối đa ~20 giây)…";
    load(true).then(function () { btnCheck.disabled = false; note.textContent = "Đã kiểm tra kết nối."; });
  });
  stage.addEventListener("dblclick", function () { btnFs.click(); });

  load(false);
  setInterval(function () { load(false); }, 15000);
})();
