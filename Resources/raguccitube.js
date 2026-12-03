// RAGUCCI TUBE — rebrands YouTube (m.youtube.com + desktop) into RAGUCCI's own identity:
// gold/burgundy accents instead of YouTube red, the RAGUCCI TUBE wordmark in place of the logo.
// Ad removal lives in youtube.js; this file is identity + theme only.
(function () {
  'use strict';
  if (!/youtube\.com/.test(location.hostname)) return;

  var GOLD = '#d4af37', GOLDSOFT = '#e8c56a', BURG = '#8c2b3b', CHARCOAL = '#120f11';

  function injectCSS() {
    if (document.getElementById('ragtube-css')) return;
    var css =
      /* recolor YouTube's red accents to RAGUCCI gold */
      '.ytp-play-progress,.ytp-swatch-background-color,.ytProgressBarLineProgressBarPlayed,' +
      '.ytProgressBarPlayheadProgressBarPlayhead,.YtProgressBarLineProgressBarPlayed{background:' + GOLD + ' !important;}' +
      '.ytp-scrubber-button,.ytp-play-progress{color:' + GOLD + ' !important;}' +
      'ytm-pivot-bar-item-renderer[active] .pivot-bar-item-tab,' +
      '.pivot-bar-item-tab[aria-selected="true"]{color:' + GOLD + ' !important;}' +
      /* subscribe / primary buttons */
      'button[aria-label*="Abonn"],button[aria-label*="Subscribe"],.yt-spec-button-shape-next--filled{' +
      'background:linear-gradient(135deg,' + BURG + ',' + GOLD + ') !important;border:none !important;}' +
      /* top bar touch of burgundy */
      '.mobile-topbar-header,ytm-mobile-topbar-renderer,#masthead-container,ytd-masthead{' +
      'background:linear-gradient(180deg,rgba(140,43,59,.22),rgba(18,15,17,0)) !important;}' +
      /* the RAGUCCI TUBE wordmark */
      '#ragtube-brand{display:inline-flex;align-items:center;gap:6px;font-weight:800;font-size:17px;' +
      'letter-spacing:.3px;font-family:-apple-system,"Segoe UI",sans-serif;}' +
      '#ragtube-brand b{color:' + GOLD + ';} #ragtube-brand span{color:#f3ede2;}' +
      '#ragtube-brand .dot{width:17px;height:17px;border-radius:5px;' +
      'background:linear-gradient(135deg,' + BURG + ',' + GOLD + ');box-shadow:0 0 0 1px rgba(212,175,55,.5);}';
    var s = document.createElement('style');
    s.id = 'ragtube-css'; s.textContent = css;
    (document.head || document.documentElement).appendChild(s);
  }

  function brandNode() {
    var b = document.createElement('div');
    b.id = 'ragtube-brand';
    b.innerHTML = '<span class="dot"></span><b>RAGUCCI</b><span>TUBE</span>';
    return b;
  }

  // Replace the YouTube logo with the RAGUCCI TUBE wordmark.
  function rebrandLogo() {
    var logos = document.querySelectorAll(
      'ytm-logo, .topbar-logo, a[title="YouTube"], ytd-topbar-logo-renderer, #logo, #logo-icon'
    );
    for (var i = 0; i < logos.length; i++) {
      var el = logos[i];
      if (el.dataset.ragtube) continue;
      el.dataset.ragtube = '1';
      el.innerHTML = '';
      el.appendChild(brandNode());
      el.style.opacity = '1';
    }
  }

  function tick() { try { injectCSS(); rebrandLogo(); } catch (e) {} }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', tick);
  tick();
  setInterval(tick, 500);
  try { new MutationObserver(tick).observe(document.documentElement, { childList: true, subtree: true }); } catch (e) {}
})();
