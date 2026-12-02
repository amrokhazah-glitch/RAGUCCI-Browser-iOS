import SwiftUI
import WebKit

// One browser tab = one WKWebView plus its observable state.
final class WebTab: ObservableObject, Identifiable {
    let id = UUID()
    let webView: WKWebView

    @Published var title: String = "تبويب جديد"
    @Published var urlString: String = ""
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false
    @Published var progress: Double = 0
    @Published var isHome = true

    private var obs: [NSKeyValueObservation] = []

    init(configuration: WKWebViewConfiguration) {
        let w = WKWebView(frame: .zero, configuration: configuration)
        w.customUserAgent = WebTab.mobileUA
        w.allowsBackForwardNavigationGestures = true
        w.scrollView.contentInsetAdjustmentBehavior = .never
        w.isOpaque = false
        w.backgroundColor = UIColor(red: 0x14/255, green: 0x11/255, blue: 0x13/255, alpha: 1)
        self.webView = w

        obs.append(w.observe(\.title, options: [.new]) { [weak self] wv, _ in
            DispatchQueue.main.async { if let t = wv.title, !t.isEmpty { self?.title = t } }
        })
        obs.append(w.observe(\.url, options: [.new]) { [weak self] wv, _ in
            DispatchQueue.main.async {
                let u = wv.url?.absoluteString ?? ""
                self?.urlString = u
                self?.isHome = u.isEmpty || u.hasSuffix("newtab.html")
                self?.canGoBack = wv.canGoBack
                self?.canGoForward = wv.canGoForward
            }
        })
        obs.append(w.observe(\.estimatedProgress, options: [.new]) { [weak self] wv, _ in
            DispatchQueue.main.async { self?.progress = wv.estimatedProgress }
        })
        obs.append(w.observe(\.isLoading, options: [.new]) { [weak self] wv, _ in
            DispatchQueue.main.async { self?.isLoading = wv.isLoading }
        })
    }

    static let mobileUA = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

    var displayAddress: String {
        if isHome { return "" }
        if let host = URL(string: urlString)?.host { return host }
        return urlString
    }
}
