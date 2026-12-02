import SwiftUI

// Persisted user settings.
final class AppSettings: ObservableObject {
    @AppStorage("adBlock")  var adBlock: Bool = true
    @AppStorage("darkWeb")  var darkWeb: Bool = false      // force dark mode on light sites
    @AppStorage("ytMobile") var ytMobile: Bool = true      // open YouTube as the mobile site
    @AppStorage("safeBrowse") var safeBrowse: Bool = true  // block known-malicious hosts
}
