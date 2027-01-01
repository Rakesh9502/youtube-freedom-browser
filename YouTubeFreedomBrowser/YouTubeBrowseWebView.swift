import SwiftUI
import WebKit

enum YouTubeWebProcessPool {
    static let shared = WKProcessPool()
}

/// A separate browsing surface used while the original YouTube player
/// remains alive underneath it during Picture in Picture.
struct YouTubeBrowseWebView: UIViewRepresentable {

    @Binding var webView: WKWebView?

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.processPool = YouTubeWebProcessPool.shared
        configuration.websiteDataStore = .default()
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true

        let view = WKWebView(frame: .zero, configuration: configuration)
        view.allowsBackForwardNavigationGestures = true
        view.isOpaque = false
        view.backgroundColor = .black
        webView = view

        if let url = URL(string: "https://m.youtube.com") {
            view.load(URLRequest(url: url))
        }

        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
