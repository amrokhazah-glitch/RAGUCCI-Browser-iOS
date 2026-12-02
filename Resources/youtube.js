// YouTube ad remover (mobile + desktop web). Skips video ads and strips ad slots.
(function () {
  'use strict';
  if (!/youtube\.com$|\.youtube\.com$|youtube\.com/.test(location.hostname)) return;

  var AD_SLOTS = [
    'ytd-promoted-video-renderer', 'ytd-display-ad-renderer', 'ytd-ad-slot-renderer',
    'ytd-in-feed-ad-layout-renderer', 'ytd-promoted-sparkles-web-renderer',
    'ytm-promoted-video-renderer', 'ytm-companion-ad-renderer', 'ytm-promoted-sparkles-web-renderer',
    '.ytp-ad-overlay-container', '.ytp-ad-overlay-slot', '#masthead-ad', '#player-ads',
    'ad-slot-renderer', 'ytm-rich-item-renderer:has(ytd-ad-slot-renderer)'
  ];

  var SKIP_BTNS = [
    '.ytp-ad-skip-button', '.ytp-ad-skip-button-modern',
    '.ytp-skip-ad-button', '.ytp-ad-skip-button-container button'
  ];

  function tick() {
    try {
      // 1) click any skip button
      SKIP_BTNS.forEach(function (sel) {
        document.querySelectorAll(sel).forEach(function (b) { try { b.click(); } catch (e) {} });
      });

      // 2) if a video ad is playing, jump to its end (fastest skip) and mute it
      var adOn = document.querySelector('.ad-showing, .ytp-ad-player-overlay, .ad-interrupting');
      var v = document.querySelector('video');
      if (adOn && v && isFinite(v.duration) && v.duration > 0) {
        try { v.muted = true; v.currentTime = v.duration; } catch (e) {}
      }

      // 3) remove ad slots from the feed / sidebar
      AD_SLOTS.forEach(function (sel) {
        try { document.querySelectorAll(sel).forEach(function (e) { e.remove(); }); } catch (e) {}
      });
    } catch (e) {}
  }

  setInterval(tick, 300);
  tick();
})();
