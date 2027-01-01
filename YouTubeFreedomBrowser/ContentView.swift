import SwiftUI
import WebKit

struct ContentView: View {
    @State private var webView: WKWebView?
    @State private var browseWebView: WKWebView?
    @State private var isPiPActive = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // Keep the original player WebView alive for the lifetime of PiP.
            YouTubeWebView(
                webView: $webView,
                isPiPActive: $isPiPActive
            )
            .ignoresSafeArea(edges: .bottom)
            .allowsHitTesting(!isPiPActive)

            // Once PiP begins, place a second shared-session WebView above
            // the player so navigation does not replace the active video page.
            if isPiPActive {
                YouTubeBrowseWebView(webView: $browseWebView)
                    .ignoresSafeArea(edges: .bottom)
                    .transition(.opacity)
            }
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
    }
}
