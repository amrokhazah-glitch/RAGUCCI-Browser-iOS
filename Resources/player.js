const q = new URLSearchParams(location.search);
const src = q.get('src') || '';
const startAt = parseFloat(q.get('t') || '0') || 0;
const title = q.get('title') || '';
let fileSrcs = [];
try { fileSrcs = JSON.parse(q.get('srcs') || '[]') || []; } catch {}

const $ = (id) => document.getElementById(id);
const v = $('v');
const stage = $('stage');
$('ttl').textContent = title;
document.title = (title ? title + ' — ' : '') + 'مشغّل RAGUCCI';

const fmt = (s) => {
  if (!isFinite(s) || s < 0) s = 0;
  const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), x = Math.floor(s % 60);
  const p = (n) => String(n).padStart(2, '0');
  return (h ? h + ':' + p(m) : m) + ':' + p(x);
};

// load the video — HLS (.m3u8) streams go through hls.js; plain files load natively.
const showErr = () => { $('spin').style.display = 'none'; $('err').classList.add('show'); };
const isHls = /\.m3u8(\?|#|$)/i.test(src);
let hls = null;
if (src) {
  // For HLS prefer hls.js (gives adaptive quality levels); Chromium's canPlayType lies ("maybe")
  // and native HLS has no quality API, so only fall back to native when hls.js can't run.
  if (isHls && window.Hls && Hls.isSupported()) {
    // Big forward buffer so skipping ±10s lands in already-downloaded video (no re-wait).
    hls = new Hls({
      enableWorker: true, lowLatencyMode: false,
      maxBufferLength: 60, maxMaxBufferLength: 1800, backBufferLength: 90,
      maxBufferSize: 200 * 1000 * 1000, startFragPrefetch: true,
      capLevelToPlayerSize: false, // allow full 1080p even when the window is smaller
      xhrSetup: (xhr) => { xhr.withCredentials = false; },
    });
    hls.loadSource(src);
    hls.attachMedia(v);
    hls.on(Hls.Events.ERROR, (_e, data) => { if (data && data.fatal) showErr(); });
    hls.on(Hls.Events.MANIFEST_PARSED, () => buildQuality());
    hls.on(Hls.Events.LEVEL_SWITCHED, () => { if (hls.autoLevelEnabled) qualityLabel(); });
  } else {
    v.src = src; // mp4/webm, or native HLS where hls.js isn't supported
  }
}
let pendingSeek = startAt; // where to resume after a (re)load — start time, or current time on a quality switch
v.addEventListener('loadedmetadata', () => {
  $('spin').style.display = 'none';
  stage.classList.remove('loading');
  if (pendingSeek && pendingSeek < (v.duration || 1e9)) { try { v.currentTime = pendingSeek; } catch {} }
  pendingSeek = 0;
  v.play().catch(() => {});
});
v.addEventListener('error', showErr);

// ---- controls ----
const play = $('play');
const toggle = () => { v.paused ? v.play().catch(() => {}) : v.pause(); };
play.addEventListener('click', toggle);
v.addEventListener('click', toggle);
v.addEventListener('dblclick', () => $('full').click()); // double-click = fullscreen
v.addEventListener('play', () => { play.textContent = '⏸'; });
v.addEventListener('pause', () => { play.textContent = '▶'; });
$('back').addEventListener('click', () => { v.currentTime = Math.max(0, v.currentTime - 10); });
$('fwd').addEventListener('click', () => { v.currentTime = Math.min(v.duration || 1e9, v.currentTime + 10); });

const seek = $('seek');
let seeking = false;
seek.addEventListener('input', () => { seeking = true; if (v.duration) v.currentTime = (seek.value / 1000) * v.duration; });
seek.addEventListener('change', () => { seeking = false; });
v.addEventListener('timeupdate', () => {
  if (v.duration && !seeking) seek.value = String((v.currentTime / v.duration) * 1000);
  $('time').textContent = fmt(v.currentTime) + ' / ' + fmt(v.duration);
});

const vol = $('vol');
const setVolIcon = () => { $('mute').textContent = v.muted || v.volume === 0 ? '🔇' : (v.volume < 0.5 ? '🔉' : '🔊'); };
// remember the last volume for next time
try { const sv = parseFloat(localStorage.getItem('rag-vol')); if (isFinite(sv)) { v.volume = sv; vol.value = String(sv); } } catch {}
$('mute').addEventListener('click', () => { v.muted = !v.muted; setVolIcon(); });
vol.addEventListener('input', () => { v.volume = parseFloat(vol.value); v.muted = false; setVolIcon(); });
v.addEventListener('volumechange', () => {
  if (!vol.matches(':active')) vol.value = String(v.muted ? 0 : v.volume);
  setVolIcon();
  try { localStorage.setItem('rag-vol', String(v.volume)); } catch {}
});

// speed
const speedMenu = $('speedMenu');
[0.5, 0.75, 1, 1.25, 1.5, 2].forEach((r) => {
  const d = document.createElement('div');
  d.textContent = r === 1 ? 'عادي' : r + 'x'; d.dataset.r = r;
  d.addEventListener('click', () => { v.playbackRate = r; $('speed').textContent = r + 'x'; mark(); speedMenu.classList.remove('show'); });
  speedMenu.append(d);
});
function mark() { speedMenu.querySelectorAll('div').forEach((d) => d.classList.toggle('on', parseFloat(d.dataset.r) === v.playbackRate)); }
$('speed').addEventListener('click', (e) => { e.stopPropagation(); qualityMenu.classList.remove('show'); speedMenu.classList.toggle('show'); mark(); });

// quality (HLS only) — list the real resolutions the stream offers, plus Auto.
const quality = $('quality');
const qualityMenu = $('qualityMenu');
function qualityLabel() {
  if (!hls) return;
  if (hls.autoLevelEnabled) {
    const lv = hls.levels[hls.currentLevel];
    quality.textContent = lv && lv.height ? 'تلقائي · ' + lv.height + 'p' : 'تلقائي';
  } else {
    const lv = hls.levels[hls.currentLevel];
    quality.textContent = lv && lv.height ? lv.height + 'p' : 'الجودة';
  }
}
function buildQuality() {
  if (!hls) return;
  const levels = (hls.levels || []).map((l, i) => ({ i, h: l.height || 0 })).filter((l) => l.h > 0);
  if (levels.length < 2) return; // only one quality — nothing to choose
  levels.sort((a, b) => b.h - a.h);
  qualityMenu.innerHTML = '';
  const addItem = (label, level) => {
    const d = document.createElement('div');
    d.textContent = label; d.dataset.level = level;
    d.addEventListener('click', () => { hls.currentLevel = level; qualityLabel(); qmark(); qualityMenu.classList.remove('show'); });
    qualityMenu.append(d);
  };
  addItem('تلقائي', -1);
  for (const l of levels) addItem(l.h + 'p', l.i);
  quality.style.display = '';
  qualityLabel();
}
function qmark() {
  const cur = hls && !hls.autoLevelEnabled ? hls.currentLevel : -1;
  qualityMenu.querySelectorAll('div').forEach((d) => d.classList.toggle('on', parseInt(d.dataset.level, 10) === cur));
}

// quality for progressive files (MP4): each captured file is a selectable quality.
let currentFileUrl = src;
const fileLabel = (h) => (h ? h + 'p' : 'الأصلية');
function switchFile(url) {
  pendingSeek = v.currentTime; // resume where we are after the new file loads
  currentFileUrl = url;
  $('spin').style.display = '';
  v.src = url;
  v.load();
}
function buildQualityFiles(list) {
  const items = (list || []).filter((s) => s && s.url);
  if (!items.length) return;
  // dedupe by url, sort best-first
  const seen = new Set();
  const uniq = items.filter((s) => (seen.has(s.url) ? false : seen.add(s.url)));
  uniq.sort((a, b) => (b.height || 0) - (a.height || 0));
  qualityMenu.innerHTML = '';
  for (const it of uniq) {
    const d = document.createElement('div');
    d.textContent = fileLabel(it.height); d.dataset.url = it.url;
    d.addEventListener('click', () => {
      if (it.url !== currentFileUrl) switchFile(it.url);
      quality.textContent = fileLabel(it.height); fmark(); qualityMenu.classList.remove('show');
    });
    qualityMenu.append(d);
  }
  const cur = uniq.find((it) => it.url === src) || uniq[0];
  quality.textContent = fileLabel(cur.height);
  quality.style.display = '';
  fmark();
}
function fmark() { qualityMenu.querySelectorAll('div').forEach((d) => d.classList.toggle('on', d.dataset.url === currentFileUrl)); }

quality.addEventListener('click', (e) => { e.stopPropagation(); speedMenu.classList.remove('show'); qualityMenu.classList.toggle('show'); (hls ? qmark : fmark)(); });

document.addEventListener('click', () => { speedMenu.classList.remove('show'); qualityMenu.classList.remove('show'); });

$('pip').addEventListener('click', () => { try { document.pictureInPictureElement ? document.exitPictureInPicture() : v.requestPictureInPicture(); } catch {} });
$('full').addEventListener('click', () => { try { document.fullscreenElement ? document.exitFullscreen() : stage.requestFullscreen(); } catch {} });

// auto-hide controls
let idle;
const wake = () => { stage.classList.remove('idle'); clearTimeout(idle); idle = setTimeout(() => { if (!v.paused) stage.classList.add('idle'); }, 2600); };
document.addEventListener('mousemove', wake);
v.addEventListener('pause', () => stage.classList.remove('idle'));
wake();

document.addEventListener('keydown', (e) => {
  if (e.key === ' ' || e.key === 'k') { e.preventDefault(); toggle(); }
  else if (e.key === 'ArrowLeft') { v.currentTime = Math.max(0, v.currentTime - 10); }
  else if (e.key === 'ArrowRight') { v.currentTime = Math.min(v.duration || 1e9, v.currentTime + 10); }
  else if (e.key === 'ArrowUp') { v.volume = Math.min(1, v.volume + 0.1); }
  else if (e.key === 'ArrowDown') { v.volume = Math.max(0, v.volume - 0.1); }
  else if (e.key === 'f') { $('full').click(); }
  else if (e.key === 'm') { $('mute').click(); }
  wake();
});

setVolIcon();

// progressive-file qualities are known up-front (from the URL) — build the menu now that the
// controls exist. HLS builds its menu later, when the manifest is parsed.
if (!hls && fileSrcs.length) buildQualityFiles(fileSrcs);
