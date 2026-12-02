import WebKit

// Ad blocking = network-level content rules (WKContentRuleList, same tech as Safari content
// blockers) + injected JavaScript that hides ad slots and skips YouTube ads.
enum AdBlock {
    // Injected into every frame at document start.
    static func injectUserScripts(into ucc: WKUserContentController) {
        for name in ["cosmetic", "youtube"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "js"),
                  let src = try? String(contentsOf: url, encoding: .utf8) else { continue }
            ucc.addUserScript(WKUserScript(source: src, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        }
    }

    // Compile the bundled rules and attach them, then call completion.
    static func apply(to web: WKWebView, completion: @escaping () -> Void) {
        guard let url = Bundle.main.url(forResource: "adblock", withExtension: "json"),
              let json = try? String(contentsOf: url, encoding: .utf8) else { completion(); return }
        WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "ragucci-adblock",
                                                                encodedContentRuleList: json) { list, _ in
            if let list = list { web.configuration.userContentController.add(list) }
            completion()
        }
    }
}
