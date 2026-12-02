# RAGUCCI Browser — iOS

A private iPhone browser for MR.RAGUCCI: RAGUCCI identity, mobile layout,
mobile-YouTube by default, and ad blocking (WKContentRuleList network rules +
injected JS that strips/skip YouTube ads).

> Separate project from the desktop (Electron) RAGUCCI Browser and from the
> RAGUCCI BOT. iOS can't run Electron, so this is a native WKWebView app.

## How a build is produced
There is no Mac here, so GitHub Actions builds it:
1. Push to `main` (or run the workflow manually).
2. The **Build iOS (unsigned IPA)** workflow compiles on a macOS runner and
   uploads `RAGUCCIBrowser-unsigned.ipa` as an artifact.
3. Download that `.ipa` and **sign it** with your signing tool, then install
   on the iPhone.

## Layout
- `Sources/` — SwiftUI app (`WebView` wraps `WKWebView`).
- `Resources/adblock.json` — network content-blocker rules.
- `Resources/cosmetic.js`, `Resources/youtube.js` — injected ad cleanup.
- `project.yml` — XcodeGen project definition (the `.xcodeproj` is generated in CI).
- `.github/workflows/ios.yml` — the unsigned-IPA build.
