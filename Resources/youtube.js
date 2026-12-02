// RAGUCCI YouTube ad remover — mobile (m.youtube.com) + desktop web.
// Skips video ads instantly and strips every ad slot. Runs in all frames.
(function () {
  'use strict';
  if (!/youtube\.com/.test(location.hostname) && !/youtube-nocookie\.com/.test(location.hostname)) return;

  var SLOTS = [
    'ytd-promoted-video-renderer', 'ytd-display-ad-renderer', 'ytd-ad-slot-renderer',
    'ytd-in-feed-ad-layout-renderer', 'ytd-promoted-sparkles-web-renderer',
    'ytd-promoted-sparkles-text-search-renderer', 'ytd-banner-promo-renderer',
    'ytd-statement-banner-renderer', 'ytd-brand-video-shelf-renderer', 'ytd-brand-video-singleton-renderer',
    'ytm-promoted-video-renderer', 'ytm-companion-ad-renderer', 'ytm-promoted-sparkles-web-renderer',
    'ytm-promoted-sparkles-text-search-renderer', 'ytm-compact-promoted-video-renderer',
    'ytm-companion-slot', 'ad-slot-renderer', 'ytm-rich-item-renderer:has(ytd-ad-slot-renderer)',
    '#masthead-ad', '#player-ads', '.ytp-ad-overlay-container', '.ytp-ad-overlay-slot',
    '.ytp-ad-message-container', '.ytp-ad-image-overlay', '.companion-ad', '#offer-module'
  ];

  var SKIP = [
    '.ytp-ad-skip-button', '.ytp-ad-skip-button-modern', '.ytp-skip-ad-button',
    '.ytp-ad-skip-button-container button', '.ytp-ad-skip-button-slot button',
    'button[class*="skip"]'
  ];

  function killAds() {
    try {
      // 1) click any skip button present
      for (var i = 0; i < SKIP.length; i++) {
        var bs = document.querySelectorAll(SKIP[i]);
        for (var j = 0; j < bs.length; j++) { try { bs[j].click(); } catch (e) {} }
      }

      // 2) if a video ad is playing, mute and jump straight to the end
      var player = document.querySelector('.ad-showing, .ad-interrupting, .ytp-ad-player-overlay, .ytp-ad-player-overlay-layout');
      var v = document.querySelector('video');
      if (player && v && isFinite(v.duration) && v.duration > 0) {
        try { v.muted = true; if (v.currentTime < v.duration - 0.2) v.currentTime = v.duration; v.play(); } catch (e) {}
      }

      // 3) remove every ad slot
      for (var k = 0; k < SLOTS.length; k++) {
        try {
          var els = document.querySelectorAll(SLOTS[k]);
          for (var m = 0; m < els.length; m++) els[m].remove();
        } catch (e) {}
      }
    } catch (e) {}
  }

  setInterval(killAds, 250);
  document.addEventListener('DOMContentLoaded', killAds);
  killAds();
})();
