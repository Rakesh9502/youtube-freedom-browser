import SwiftUI
import WebKit

struct ContentView: View {
    @State private var webView: WKWebView?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            YouTubeWebView(webView: $webView)
                .ignoresSafeArea()
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
    }
}
