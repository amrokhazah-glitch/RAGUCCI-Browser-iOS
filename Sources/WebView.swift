import SwiftUI
import WebKit

struct WebView: UIViewRepresentable {
    @ObservedObject var model: BrowserModel

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let ucc = WKUserContentController()
        AdBlock.injectUserScripts(into: ucc)
        config.userContentController = ucc
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.defaultWebpagePreferences.preferredContentMode = .mobile

        let web = WKWebView(frame: .zero, configuration: config)
        web.customUserAgent = Coordinator.mobileUA
        web.allowsBackForwardNavigationGestures = true
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.backgroundColor = UIColor(red: 0x14/255, green: 0x11/255, blue: 0x13/255, alpha: 1)
        web.isOpaque = false
        context.coordinator.web = web
        context.coordinator.observe(web)

        AdBlock.apply(to: web) {
            if web.url == nil { web.load(URLRequest(url: BrowserModel.home)) }
        }
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        guard let cmd = model.pending else { return }
        DispatchQueue.main.async { model.pending = nil }
        switch cmd {
        case .load(let url): web.load(URLRequest(url: url))
        case .back:    if web.canGoBack { web.goBack() }
        case .forward: if web.canGoForward { web.goForward() }
        case .reload:  web.reload()
        case .stop:    web.stopLoading()
        case .home:    web.load(URLRequest(url: BrowserModel.home))
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        static let mobileUA = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        let model: BrowserModel
        weak var web: WKWebView?
        private var obs: [NSKeyValueObservation] = []
        init(model: BrowserModel) { self.model = model }

        func observe(_ web: WKWebView) {
            obs.append(web.observe(\.url, options: [.new]) { [weak self] w, _ in
                DispatchQueue.main.async {
                    self?.model.currentURL = w.url
                    if let u = w.url { self?.model.addressText = u.absoluteString }
                    self?.model.canGoBack = w.canGoBack
                    self?.model.canGoForward = w.canGoForward
                }
            })
            obs.append(web.observe(\.estimatedProgress, options: [.new]) { [weak self] w, _ in
                DispatchQueue.main.async { self?.model.progress = w.estimatedProgress }
            })
            obs.append(web.observe(\.isLoading, options: [.new]) { [weak self] w, _ in
                DispatchQueue.main.async { self?.model.isLoading = w.isLoading }
            })
        }

        // Open popups / target=_blank in the same view (blocks ad pop-up windows).
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = navigationAction.request.url, navigationAction.targetFrame == nil {
                webView.load(URLRequest(url: url))
            }
            return nil
        }
    }
}
