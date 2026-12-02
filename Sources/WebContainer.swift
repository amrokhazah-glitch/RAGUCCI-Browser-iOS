import SwiftUI
import WebKit

// Shows the active tab's WKWebView, swapping it in when the active tab changes.
struct WebContainer: UIViewRepresentable {
    @ObservedObject var state: BrowserState

    func makeUIView(context: Context) -> UIView {
        let host = UIView()
        host.backgroundColor = UIColor(red: 0x14/255, green: 0x11/255, blue: 0x13/255, alpha: 1)
        return host
    }

    func updateUIView(_ host: UIView, context: Context) {
        guard let web = state.active?.webView else { return }
        if web.superview === host { return }
        host.subviews.forEach { $0.removeFromSuperview() }
        web.frame = host.bounds
        web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.addSubview(web)
    }
}
