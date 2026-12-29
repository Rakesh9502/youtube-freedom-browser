import SwiftUI
import WebKit

struct ContentView: View {
    @State private var webView: WKWebView?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            YouTubeWebView(webView: $webView)
                // Respect the top safe area so YouTube's header stays below
                // the Dynamic Island; extend only behind the bottom home area.
                .ignoresSafeArea(edges: .bottom)
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
    }
}
