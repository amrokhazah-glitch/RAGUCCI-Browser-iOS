import SwiftUI
import WebKit

final class BrowserModel: ObservableObject {
    @Published var addressText: String = ""
    @Published var currentURL: URL?
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false
    @Published var progress: Double = 0

    enum Command { case load(URL), back, forward, reload, stop, home }
    @Published var pending: Command?

    static let home = URL(string: "https://www.google.com")!

    func go() {
        guard let url = Self.normalize(addressText) else { return }
        pending = .load(url)
    }
    func load(_ url: URL) { addressText = url.absoluteString; pending = .load(url) }
    func back()    { pending = .back }
    func forward() { pending = .forward }
    func reload()  { pending = isLoading ? .stop : .reload }
    func home()    { pending = .home }

    // A real URL, or a Google search for plain text.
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
