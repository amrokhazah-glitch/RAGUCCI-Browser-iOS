import SwiftUI
import WebKit

final class BrowserState: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate {
    @Published var tabs: [WebTab] = []
    @Published var activeID: UUID?

    let settings: AppSettings
    let bookmarks = BookmarkStore()

    private let contentController = WKUserContentController()
    private var ruleList: WKContentRuleList?

    init(settings: AppSettings) {
        self.settings = settings
        super.init()
        rebuildUserScripts()
        compileRules()
        addTab()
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
