import SwiftUI

struct ContentView: View {
    @StateObject private var model = BrowserModel()
    @FocusState private var addressFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ZStack(alignment: .top) {
                WebView(model: model)
                if model.isLoading && model.progress < 1 {
                    GeometryReader { geo in
                        Rectangle()
                            .fill(Rag.gold)
                            .frame(width: geo.size.width * model.progress, height: 2.5)
                    }
                    .frame(height: 2.5)
                }
            }
            bottomBar
        }
        .background(Rag.charcoal.ignoresSafeArea())
    }

    // MARK: top bar — RAGUCCI mark + address + reload
    private var topBar: some View {
        HStack(spacing: 10) {
            Text("RAGUCCI")
                .font(.system(size: 13, weight: .heavy))
                .foregroundColor(Rag.gold)
                .fixedSize()

            HStack(spacing: 8) {
                Image(systemName: model.currentURL?.scheme == "https" ? "lock.fill" : "globe")
                    .font(.system(size: 11))
                    .foregroundColor(Rag.muted)
                TextField("ابحث أو اكتب رابط", text: $model.addressText)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .keyboardType(.webSearch)
                    .submitLabel(.go)
                    .foregroundColor(Rag.ivory)
                    .font(.system(size: 15))
                    .focused($addressFocused)
                    .onSubmit { model.go(); addressFocused = false }
                if addressFocused && !model.addressText.isEmpty {
                    Button { model.addressText = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundColor(Rag.muted)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Rag.panel)
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(Rag.gold.opacity(addressFocused ? 0.6 : 0.12), lineWidth: 1))

            Button { model.reload() } label: {
                Image(systemName: model.isLoading ? "xmark" : "arrow.clockwise")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Rag.ivory)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Rag.charcoal)
    }

    // MARK: bottom bar — navigation
    private var bottomBar: some View {
        HStack {
            navButton("chevron.right", enabled: model.canGoBack) { model.back() } // RTL: back points right
            Spacer()
            navButton("chevron.left", enabled: model.canGoForward) { model.forward() }
            Spacer()
            navButton("house", enabled: true) { model.home() }
            Spacer()
            navButton("play.rectangle.on.rectangle", enabled: true) {
                model.load(URL(string: "https://m.youtube.com")!)
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(Rag.charcoal)
    }

    private func navButton(_ name: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: 19, weight: .regular))
                .foregroundColor(enabled ? Rag.ivory : Rag.muted.opacity(0.4))
        }
        .disabled(!enabled)
    }
}
