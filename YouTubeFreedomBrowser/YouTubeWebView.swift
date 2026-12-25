
import SwiftUI
import WebKit

struct YouTubeWebView: UIViewRepresentable {

    @Binding var webView: WKWebView?

    func makeUIView(context: Context) -> WKWebView {

        let configuration = WKWebViewConfiguration()

        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let view = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        view.allowsBackForwardNavigationGestures = true

        webView = view

        if let url = URL(string: "https://m.youtube.com") {
            view.load(URLRequest(url: url))
        }

        return view
    }

    func updateUIView(
        _ uiView: WKWebView,
        context: Context
    ) {}
}
