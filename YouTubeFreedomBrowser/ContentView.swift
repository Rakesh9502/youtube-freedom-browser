import SwiftUI
import WebKit

struct ContentView: View {
    @State private var webView: WKWebView?
    @State private var isPiPActive = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            YouTubeWebView(
                webView: $webView,
                isPiPActive: $isPiPActive
            )
            // Keep the top safe area clear for YouTube's header and extend
            // only behind the bottom home area.
            .ignoresSafeArea(edges: .bottom)
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
    }
}
