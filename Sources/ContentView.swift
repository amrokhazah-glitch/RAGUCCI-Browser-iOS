import SwiftUI

struct ContentView: View {
    @StateObject private var state: BrowserState
    @State private var showTabs = false
    @State private var showMenu = false
    @State private var showSettings = false
    @State private var showBookmarks = false

    init(settings: AppSettings) {
        _state = StateObject(wrappedValue: BrowserState(settings: settings))
    }

    var body: some View {
        VStack(spacing: 0) {
            if let tab = state.active {
                TopBar(state: state, tab: tab)
            }
            ZStack(alignment: .top) {
                WebContainer(state: state)
                if let tab = state.active, tab.isLoading, tab.progress < 1 {
                    GeometryReader { geo in
                        Rectangle().fill(Rag.gold)
                            .frame(width: geo.size.width * tab.progress, height: 2.5)
                    }
                    .frame(height: 2.5)
                    .allowsHitTesting(false)
                }
            }
            bottomBar
        }
        .background(Rag.charcoal.ignoresSafeArea())
        .sheet(isPresented: $showTabs) { TabsSheet(state: state) }
        .sheet(isPresented: $showBookmarks) { BookmarksSheet(state: state) }
        .sheet(isPresented: $showSettings) { SettingsSheet(state: state) }
        .fullScreenCover(isPresented: $state.openTube) { RagucciTubeView(state: state) }
        .fullScreenCover(item: $state.playerItem) { req in
            VideoPlayerView(request: req).ignoresSafeArea().background(Color.black.ignoresSafeArea())
        }
        .alert("ابدأ تشغيل الفيديو أول، بعدين اكبس زر المشغّل", isPresented: $state.noVideo) {
            Button("تمام", role: .cancel) {}
        }
        .confirmationDialog("القائمة", isPresented: $showMenu, titleVisibility: .visible) { menuButtons }
    }

    @ViewBuilder private var menuButtons: some View {
        Button("RAGUCCI TUBE") { state.openTube = true }
        Button("تبويب جديد") { state.addTab() }
        Button(isBookmarked ? "إزالة من المفضّلة" : "إضافة للمفضّلة") { toggleBookmark() }
        Button("المفضّلة") { showBookmarks = true }
        Button(state.settings.darkWeb ? "إيقاف الوضع الليلي للمواقع" : "تشغيل الوضع الليلي للمواقع") {
            state.setDarkWeb(!state.settings.darkWeb)
        }
        Button("يوتيوب") { state.openYouTube() }
        Button("الإعدادات") { showSettings = true }
        Button("إلغاء", role: .cancel) {}
    }

    private var isBookmarked: Bool {
        guard let u = state.active?.urlString, !u.isEmpty else { return false }
        return state.bookmarks.contains(u)
    }
    private func toggleBookmark() {
        guard let t = state.active, !t.urlString.isEmpty, t.urlString.hasPrefix("http") else { return }
        state.bookmarks.toggle(title: t.title, url: t.urlString)
    }

    private var bottomBar: some View {
        HStack {
            navButton("chevron.right", enabled: state.active?.canGoBack ?? false) { state.back() }
            Spacer()
            navButton("chevron.left", enabled: state.active?.canGoForward ?? false) { state.forward() }
            Spacer()
            navButton("house", enabled: true) { state.home() }
            Spacer()
            Button { showTabs = true } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 5).stroke(Rag.ivory, lineWidth: 1.8).frame(width: 21, height: 21)
                    Text("\(state.tabs.count)").font(.system(size: 11, weight: .bold)).foregroundColor(Rag.ivory)
                }
            }
            Spacer()
            navButton("line.3.horizontal", enabled: true) { showMenu = true }
        }
        .padding(.horizontal, 26)
        .padding(.top, 10)
        .padding(.bottom, 4)
        .background(
            LinearGradient(colors: [Rag.charcoal, Rag.burgundy.opacity(0.12)], startPoint: .top, endPoint: .bottom)
        )
        .overlay(Rectangle().fill(Rag.gold.opacity(0.14)).frame(height: 0.6), alignment: .top)
    }

    private func navButton(_ name: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name).font(.system(size: 18)).foregroundColor(enabled ? Rag.ivory : Rag.muted.opacity(0.4))
        }.disabled(!enabled)
    }
}

// MARK: top bar with the address field
struct TopBar: View {
    @ObservedObject var state: BrowserState
    @ObservedObject var tab: WebTab
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 5) {
                RoundedRectangle(cornerRadius: 5)
                    .fill(LinearGradient(colors: [Rag.burgundy, Rag.gold], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 16, height: 16)
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(Rag.gold.opacity(0.5), lineWidth: 0.6))
                Text("RAGUCCI").font(.system(size: 13, weight: .heavy)).foregroundColor(Rag.gold).fixedSize()
            }
            HStack(spacing: 8) {
                Image(systemName: tab.urlString.hasPrefix("https") ? "lock.fill" : "magnifyingglass")
                    .font(.system(size: 11)).foregroundColor(Rag.muted)
                TextField("ابحث أو اكتب رابط", text: $text)
                    .textInputAutocapitalization(.never).autocorrectionDisabled(true)
                    .keyboardType(.webSearch).submitLabel(.go)
                    .foregroundColor(Rag.ivory).font(.system(size: 15))
                    .focused($focused)
                    .onSubmit { state.go(text); focused = false }
                if focused && !text.isEmpty {
                    Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundColor(Rag.muted) }
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 9)
            .background(Rag.panel)
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(Rag.gold.opacity(focused ? 0.6 : 0.12), lineWidth: 1))

            Button { state.openPlayer() } label: {
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 18)).foregroundColor(Rag.gold)
            }
            Button { state.reload() } label: {
                Image(systemName: tab.isLoading ? "xmark" : "arrow.clockwise")
                    .font(.system(size: 15, weight: .semibold)).foregroundColor(Rag.ivory)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(
            LinearGradient(colors: [Rag.burgundy.opacity(0.18), Rag.charcoal], startPoint: .top, endPoint: .bottom)
        )
        .overlay(Rectangle().fill(Rag.gold.opacity(0.14)).frame(height: 0.6), alignment: .bottom)
        .onChange(of: focused) { f in
            if f { text = tab.urlString.hasPrefix("http") ? tab.urlString : "" }
            else { syncText() }
        }
        .onChange(of: tab.urlString) { _ in if !focused { syncText() } }
        .onChange(of: tab.id) { _ in syncText() }
        .onAppear { syncText() }
    }

    private func syncText() { text = tab.displayAddress }
}
