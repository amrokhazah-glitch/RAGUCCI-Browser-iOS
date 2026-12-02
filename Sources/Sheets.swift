import SwiftUI

// MARK: open tabs
struct TabsSheet: View {
    @ObservedObject var state: BrowserState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                ForEach(state.tabs) { tab in
                    Button {
                        state.select(tab); dismiss()
                    } label: {
                        HStack {
                            Image(systemName: tab.isHome ? "sparkles" : "globe").foregroundColor(Rag.gold)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(tab.title).foregroundColor(Rag.ivory).lineLimit(1)
                                Text(tab.displayAddress.isEmpty ? "تبويب جديد" : tab.displayAddress)
                                    .font(.caption).foregroundColor(Rag.muted).lineLimit(1)
                            }
                            Spacer()
                            if tab.id == state.activeID { Image(systemName: "checkmark").foregroundColor(Rag.gold) }
                            Button {
                                state.closeTab(tab)
                                if state.tabs.isEmpty { dismiss() }
                            } label: { Image(systemName: "xmark").foregroundColor(Rag.muted) }
                            .buttonStyle(.borderless)
                        }
                    }
                    .listRowBackground(Rag.panel)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Rag.charcoal)
            .navigationTitle("التبويبات")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { state.addTab(); dismiss() } label: { Image(systemName: "plus") }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: bookmarks
struct BookmarksSheet: View {
    @ObservedObject var state: BrowserState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                if state.bookmarks.items.isEmpty {
                    Text("ما في مفضّلة بعد").foregroundColor(Rag.muted).listRowBackground(Rag.panel)
                }
                ForEach(state.bookmarks.items) { bm in
                    Button {
                        if let u = URL(string: bm.url) { state.load(u) }; dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "star.fill").foregroundColor(Rag.gold)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(bm.title).foregroundColor(Rag.ivory).lineLimit(1)
                                Text(bm.url).font(.caption).foregroundColor(Rag.muted).lineLimit(1)
                            }
                        }
                    }
                    .listRowBackground(Rag.panel)
                }
                .onDelete { state.bookmarks.remove(at: $0) }
            }
            .scrollContentBackground(.hidden)
            .background(Rag.charcoal)
            .navigationTitle("المفضّلة")
            .navigationBarTitleDisplayMode(.inline)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: settings
struct SettingsSheet: View {
    @ObservedObject var state: BrowserState
    @ObservedObject var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    init(state: BrowserState) {
        _state = ObservedObject(wrappedValue: state)
        _settings = ObservedObject(wrappedValue: state.settings)
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("الخصوصية والإعلانات")) {
                    Toggle("حاجب الإعلانات", isOn: Binding(
                        get: { settings.adBlock },
                        set: { state.setAdBlock($0) }))
                    Toggle("حماية من المواقع الخبيثة", isOn: $settings.safeBrowse)
                }
                Section(header: Text("العرض")) {
                    Toggle("الوضع الليلي للمواقع", isOn: Binding(
                        get: { settings.darkWeb },
                        set: { state.setDarkWeb($0) }))
                    Toggle("يوتيوب نسخة الموبايل", isOn: $settings.ytMobile)
                }
                Section {
                    HStack { Text("RAGUCCI Browser"); Spacer(); Text("نسخة الموبايل").foregroundColor(Rag.muted) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Rag.charcoal)
            .tint(Rag.gold)
            .navigationTitle("الإعدادات")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("تمام") { dismiss() } } }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}
