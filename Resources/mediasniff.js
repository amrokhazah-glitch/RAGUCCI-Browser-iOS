// Records the real video stream URLs a page requests (HLS .m3u8 / DASH .mpd / .mp4),
// so the RAGUCCI-player button can open them even when the page hides them behind a blob.
(function () {
  'use strict';
  if (window.__ragSniff) return; window.__ragSniff = true;
  window.__ragMedia = window.__ragMedia || { manifest: null, file: null };

  function note(url) {
    if (typeof url !== 'string') return;
    if (/\.m3u8(\?|#|$)/i.test(url)) { if (!window.__ragMedia.manifest) window.__ragMedia.manifest = url; }
    else if (/\.mpd(\?|#|$)/i.test(url)) { if (!window.__ragMedia.manifest) window.__ragMedia.manifest = url; }
    else if (/\.(mp4|m4v|webm|mov)(\?|#|$)/i.test(url)) { window.__ragMedia.file = url; }
  }

  try {
    var of = window.fetch;
    window.fetch = function (i) {
      try { note(typeof i === 'string' ? i : (i && i.url)); } catch (e) {}
      return of.apply(this, arguments);
    };
  } catch (e) {}

  try {
    var oo = XMLHttpRequest.prototype.open;
    XMLHttpRequest.prototype.open = function (m, u) {
      try { note(u); } catch (e) {}
      return oo.apply(this, arguments);
    };
  } catch (e) {}

  // Called by the app's player button. Returns the best source + play position.
  window.__ragFindVideo = function () {
    var vids = [].slice.call(document.getElementsByTagName('video')).filter(function (v) { return v.isConnected; });
    var best = null, area = -1, time = 0;
    for (var i = 0; i < vids.length; i++) {
      var r = vids[i].getBoundingClientRect(); var a = r.width * r.height;
      if (a >= area) { area = a; best = vids[i]; }
    }
    if (best) { time = best.currentTime || 0; try { best.pause(); } catch (e) {} }
    var direct = best && (best.currentSrc || best.src) || '';
    var isHttp = /^https?:/i.test(direct);
    var src = window.__ragMedia.manifest || (isHttp ? direct : '') || window.__ragMedia.file || '';
    return JSON.stringify({ src: src, time: Math.floor(time), title: document.title, referer: location.href });
  };
})();
