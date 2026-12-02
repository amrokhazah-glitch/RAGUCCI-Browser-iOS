// RAGUCCI dark mode for websites. Toggled from the app by setting window.__ragDark.
// Applies a tuned invert filter to pages that are not already dark, and leaves images/video alone.
(function () {
  'use strict';
  var STYLE_ID = 'ragucci-dark';

  function pageIsDark() {
    try {
      var bg = getComputedStyle(document.body || document.documentElement).backgroundColor || '';
      var m = bg.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
      if (!m) return false;
      var lum = (parseInt(m[1]) * 0.299 + parseInt(m[2]) * 0.587 + parseInt(m[3]) * 0.114);
      return lum < 80; // already a dark page
    } catch (e) { return false; }
  }

  function enable() {
    if (document.getElementById(STYLE_ID)) return;
    if (pageIsDark()) return; // don't invert already-dark sites
    var css =
      'html { filter: invert(1) hue-rotate(180deg) !important; background: #0e0c0d !important; }' +
      'img, picture, video, canvas, svg, [style*="background-image"], iframe, ' +
      '[class*="logo"], [class*="avatar"], [class*="emoji"], image { filter: invert(1) hue-rotate(180deg) !important; }';
    var s = document.createElement('style');
    s.id = STYLE_ID; s.textContent = css;
    (document.head || document.documentElement).appendChild(s);
  }

  function disable() {
    var s = document.getElementById(STYLE_ID);
    if (s) s.remove();
  }

  window.__ragSetDark = function (on) { on ? enable() : disable(); };
  // apply initial state passed in by the app
  if (window.__ragDark === true) {
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', enable);
    else enable();
  }
})();
