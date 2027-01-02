import SwiftUI
import WebKit

struct ContentView: View {
    @State private var webView: WKWebView?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            YouTubeWebView(webView: $webView)
                // Let the webpage paint edge-to-edge. Safe-area spacing for
                // interactive webpage controls is handled inside the page.
                .ignoresSafeArea()
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
    }
}
