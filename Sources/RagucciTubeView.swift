import SwiftUI
import WebKit

// Shows one already-made WKWebView (the TUBE sub-app's own web view).
struct SingleWebView: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

// RAGUCCI TUBE — a full-screen YouTube experience with its own RAGUCCI chrome,
// launched from inside the browser (an app within the app).
struct RagucciTubeView: View {
    @ObservedObject var state: BrowserState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            topBar
            SingleWebView(webView: state.tubeWebView)
        }
        .background(Color(red: 0x0e/255, green: 0x0c/255, blue: 0x0d/255).ignoresSafeArea())
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.down").font(.system(size: 16, weight: .semibold)).foregroundColor(Rag.ivory)
            }
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(LinearGradient(colors: [Rag.burgundy, Rag.gold], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 22, height: 22)
                    .overlay(Image(systemName: "play.fill").font(.system(size: 10)).foregroundColor(.white))
                HStack(spacing: 4) {
                    Text("RAGUCCI").font(.system(size: 16, weight: .heavy)).foregroundColor(Rag.gold)
                    Text("TUBE").font(.system(size: 16, weight: .heavy)).foregroundColor(Rag.ivory)
                }
            }
            Spacer()
            Button { state.tubeWebView.reload() } label: {
                Image(systemName: "arrow.clockwise").font(.system(size: 15, weight: .semibold)).foregroundColor(Rag.ivory)
            }
            Button { state.tubeHome() } label: {
                Image(systemName: "house.fill").font(.system(size: 15)).foregroundColor(Rag.ivory)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(LinearGradient(colors: [Rag.burgundy.opacity(0.35), Color(red: 0x0e/255, green: 0x0c/255, blue: 0x0d/255)], startPoint: .top, endPoint: .bottom))
        .overlay(Rectangle().fill(Rag.gold.opacity(0.18)).frame(height: 0.6), alignment: .bottom)
    }
}
