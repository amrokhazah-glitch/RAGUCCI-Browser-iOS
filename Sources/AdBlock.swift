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

    // Compile the bundled rules and attach them to the SAME content controller the web view uses.
    static func apply(to ucc: WKUserContentController, completion: @escaping () -> Void) {
        guard let url = Bundle.main.url(forResource: "adblock", withExtension: "json"),
              let json = try? String(contentsOf: url, encoding: .utf8),
              let store = WKContentRuleListStore.default() else { completion(); return }
        store.compileContentRuleList(forIdentifier: "ragucci-adblock", encodedContentRuleList: json) { list, _ in
            if let list = list { ucc.add(list) }
            completion()
        }
    }
}
