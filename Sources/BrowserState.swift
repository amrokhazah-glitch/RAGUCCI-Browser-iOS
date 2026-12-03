import SwiftUI
import WebKit
import AuthenticationServices

final class BrowserState: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler, ASWebAuthenticationPresentationContextProviding {
    @Published var tabs: [WebTab] = []
    @Published var activeID: UUID?
    @Published var openTube = false   // present the RAGUCCI TUBE sub-app full-screen
    @Published var playerItem: PlayerRequest?   // present the native RAGUCCI player
    @Published var noVideo = false              // "start a video first" hint

    let settings: AppSettings
    let bookmarks = BookmarkStore()

    private let contentController = WKUserContentController()
    private var ruleList: WKContentRuleList?

    init(settings: AppSettings) {
        self.settings = settings
        super.init()
        rebuildUserScripts()
        contentController.add(self, name: "ragucci")   // page -> app bridge (open the TUBE sub-app)
        compileRules()
        addTab()
    }

    // The RAGUCCI TUBE sub-app runs in its own persistent web view (keeps your place between opens).
    lazy var tubeWebView: WKWebView = {
        let w = WKWebView(frame: .zero, configuration: makeConfig())
        w.customUserAgent = WebTab.mobileUA
        w.allowsBackForwardNavigationGestures = true
        w.scrollView.contentInsetAdjustmentBehavior = .never
        w.isOpaque = false
        w.backgroundColor = UIColor(red: 0x14/255, green: 0x11/255, blue: 0x13/255, alpha: 1)
        w.navigationDelegate = self
        w.uiDelegate = self
        w.load(URLRequest(url: URL(string: BrowserState.tubeAppURL)!))
        return w
    }()
    static let tubeAppURL = "https://ragucci-tube.vercel.app"
    func tubeHome() { tubeWebView.load(URLRequest(url: URL(string: BrowserState.tubeAppURL)!)) }

    func userContentController(_ u: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == "ragucci", let body = message.body as? String, body == "tube" {
            DispatchQueue.main.async { self.openTube = true }
        }
    }

    // MARK: Google sign-in for the TUBE sub-app.
    // Google blocks OAuth inside an embedded web view, so when the TUBE page tries to
    // open accounts.google.com we divert the whole sign-in into ASWebAuthenticationSession
    // (a real Safari window Google accepts). When it finishes, our /app-auth-done page
    // hands the session cookies back through the raguccitube:// scheme and we install them
    // into the TUBE web view, which then reloads signed-in.
    private var authSession: ASWebAuthenticationSession?

    func startTubeLogin() {
        guard let url = URL(string: BrowserState.tubeAppURL + "/app-auth") else { return }
        let session = ASWebAuthenticationSession(url: url, callbackURLScheme: "raguccitube") { [weak self] callbackURL, _ in
            guard let self = self, let cb = callbackURL,
                  let comps = URLComponents(url: cb, resolvingAgainstBaseURL: false),
                  let d = comps.queryItems?.first(where: { $0.name == "d" })?.value,
                  let data = Data(base64Encoded: d),
                  let arr = (try? JSONSerialization.jsonObject(with: data)) as? [[String: String]] else { return }
            self.installTubeCookies(arr)
        }
        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = false
        authSession = session
        DispatchQueue.main.async { session.start() }
    }

    private func installTubeCookies(_ cookies: [[String: String]]) {
        let store = tubeWebView.configuration.websiteDataStore.httpCookieStore
        let group = DispatchGroup()
        for c in cookies {
            guard let name = c["n"], let value = c["v"] else { continue }
            var props: [HTTPCookiePropertyKey: Any] = [
                .name: name,
                .value: value,
                .domain: "ragucci-tube.vercel.app",
                .path: "/",
                .secure: "TRUE",
                // Give the cookie a real expiry so it is persisted to disk and the
                // user stays signed in after the app is closed and reopened.
                .expires: Date(timeIntervalSinceNow: 60 * 60 * 24 * 30),
            ]
            props[HTTPCookiePropertyKey("HttpOnly")] = "YES"
            if let cookie = HTTPCookie(properties: props) {
                group.enter()
                store.setCookie(cookie) { group.leave() }
            }
        }
        group.notify(queue: .main) { [weak self] in self?.tubeHome() }
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first ?? ASPresentationAnchor()
    }

    // Divert the TUBE sub-app's top-level navigation to Google sign-in into Safari.
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if webView === tubeWebView,
           navigationAction.targetFrame?.isMainFrame == true,
           let host = navigationAction.request.url?.host,
           host.contains("accounts.google.com") || host.contains("accounts.youtube.com") {
            decisionHandler(.cancel)
            startTubeLogin()
            return
        }
        decisionHandler(.allow)
    }

    var active: WebTab? { tabs.first { $0.id == activeID } }

    // MARK: configuration shared by every tab
    private func makeConfig() -> WKWebViewConfiguration {
        let c = WKWebViewConfiguration()
        c.userContentController = contentController
        c.allowsInlineMediaPlayback = true
        c.mediaTypesRequiringUserActionForPlayback = []
        c.defaultWebpagePreferences.preferredContentMode = .mobile
        return c
    }

    private func script(_ name: String, atStart: Bool, allFrames: Bool) -> WKUserScript? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "js"),
              let src = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        return WKUserScript(source: src, injectionTime: atStart ? .atDocumentStart : .atDocumentEnd, forMainFrameOnly: !allFrames)
    }

    func rebuildUserScripts() {
        contentController.removeAllUserScripts()
        // seed the dark-mode flag for new page loads
        let flag = "window.__ragDark = \(settings.darkWeb ? "true" : "false");"
        contentController.addUserScript(WKUserScript(source: flag, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        if let s = script("mediasniff", atStart: true, allFrames: true) { contentController.addUserScript(s) }
        if let s = script("cosmetic", atStart: true, allFrames: true) { contentController.addUserScript(s) }
        if let s = script("youtube", atStart: true, allFrames: true) { contentController.addUserScript(s) }
        if let s = script("raguccitube", atStart: true, allFrames: false) { contentController.addUserScript(s) }
        if let s = script("darkmode", atStart: false, allFrames: false) { contentController.addUserScript(s) }
    }

    private func compileRules() {
        guard let url = Bundle.main.url(forResource: "adblock", withExtension: "json"),
              let json = try? String(contentsOf: url, encoding: .utf8),
              let store = WKContentRuleListStore.default() else { return }
        store.compileContentRuleList(forIdentifier: "ragucci-adblock", encodedContentRuleList: json) { [weak self] list, _ in
            guard let self = self, let list = list else { return }
            self.ruleList = list
            if self.settings.adBlock { self.contentController.add(list) }
        }
    }

    // MARK: tabs
    static var homeURL: URL? { Bundle.main.url(forResource: "newtab", withExtension: "html") }

    @discardableResult
    func addTab(_ url: URL? = nil) -> WebTab {
        let tab = WebTab(configuration: makeConfig())
        tab.webView.navigationDelegate = self
        tab.webView.uiDelegate = self
        tabs.append(tab)
        activeID = tab.id
        if let url = url { tab.webView.load(URLRequest(url: url)) }
        else { loadHome(tab) }
        return tab
    }

    func loadHome(_ tab: WebTab) {
        guard let home = BrowserState.homeURL else { return }
        tab.webView.loadFileURL(home, allowingReadAccessTo: home.deletingLastPathComponent())
    }

    func closeTab(_ tab: WebTab) {
        guard let i = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        tabs.remove(at: i)
        if tabs.isEmpty { addTab(); return }
        if activeID == tab.id { activeID = tabs[min(i, tabs.count - 1)].id }
    }

    func select(_ tab: WebTab) { activeID = tab.id }

    // MARK: navigation helpers (act on the active tab)
    func go(_ text: String) {
        guard let tab = active, let url = BrowserState.normalize(text) else { return }
        tab.webView.load(URLRequest(url: url))
    }
    func load(_ url: URL) { active?.webView.load(URLRequest(url: url)) }
    func back()    { active?.webView.goBack() }
    func forward() { active?.webView.goForward() }
    func reload()  { guard let t = active else { return }; if t.isLoading { t.webView.stopLoading() } else { t.webView.reload() } }
    func home()    { if let t = active { loadHome(t) } }
    func openYouTube() { load(URL(string: "https://m.youtube.com")!) }

    // RAGUCCI player: ask the page for the playing video's real stream, then open it in AVPlayer.
    func openPlayer() {
        guard let wc = active?.webView else { noVideo = true; return }
        wc.evaluateJavaScript("window.__ragFindVideo ? window.__ragFindVideo() : ''") { [weak self] result, _ in
            guard let self = self,
                  let s = result as? String, let data = s.data(using: .utf8),
                  let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
                  let src = obj["src"] as? String, src.hasPrefix("http"), let url = URL(string: src) else {
                DispatchQueue.main.async { self?.noVideo = true }; return
            }
            var time = 0.0
            if let t = obj["time"] as? Double { time = t } else if let t = obj["time"] as? Int { time = Double(t) }
            let referer = obj["referer"] as? String
            DispatchQueue.main.async { self.playerItem = PlayerRequest(url: url, time: time, referer: referer) }
        }
    }

    // MARK: toggles
    func setAdBlock(_ on: Bool) {
        settings.adBlock = on
        guard let rl = ruleList else { return }
        if on { contentController.add(rl) } else { contentController.remove(rl) }
    }
    func setDarkWeb(_ on: Bool) {
        settings.darkWeb = on
        rebuildUserScripts()
        for t in tabs { t.webView.evaluateJavaScript("window.__ragSetDark && window.__ragSetDark(\(on))", completionHandler: nil) }
    }

    // MARK: WKUIDelegate — open pop-ups / target=_blank as a new tab (blocks ad pop-up windows)
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url, navigationAction.targetFrame == nil {
            addTab(url)
        }
        return nil
    }

    static func normalize(_ text: String) -> URL? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { return nil }
        let looksLikeDomain = t.contains(".") && !t.contains(" ")
        if !looksLikeDomain {
            let q = t.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? t
            return URL(string: "https://www.google.com/search?q=\(q)")
        }
        if t.hasPrefix("http://") || t.hasPrefix("https://") { return URL(string: t) }
        return URL(string: "https://\(t)")
    }
}
