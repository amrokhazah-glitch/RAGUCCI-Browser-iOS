// Light cosmetic cleanup on top of the network content-blocker. Runs in every frame.
(function () {
  'use strict';
  var KILL = [
    'iframe[src*="doubleclick"]',
    'iframe[src*="googlesyndication"]',
    'iframe[src*="amazon-adsystem"]',
    'ins.adsbygoogle', '.adsbygoogle',
    '[id^="google_ads_"]', '[id^="div-gpt-ad"]',
    '.ad-container', '.ad-wrapper', '.adsbox', '[id*="sponsored-"]'
  ].join(',');

  function sweep() {
    try {
      document.querySelectorAll(KILL).forEach(function (e) { e.remove(); });
    } catch (e) {}
  }

  var started = false;
  function start() {
    if (started) return; started = true;
    sweep();
    try {
      new MutationObserver(function () { sweep(); })
        .observe(document.documentElement, { childList: true, subtree: true });
    } catch (e) {}
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start);
  } else {
    start();
  }
})();
