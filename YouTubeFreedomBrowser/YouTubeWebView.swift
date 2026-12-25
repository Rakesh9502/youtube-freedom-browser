
import SwiftUI
import WebKit

struct YouTubeWebView: UIViewRepresentable {
    @Binding var webView: WKWebView?

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()

        // Allow videos to play inside the webpage
        configuration.allowsInlineMediaPlayback = true

        // Enable Picture-in-Picture
        configuration.allowsPictureInPictureMediaPlayback = true

        // Allow playback without requiring another tap
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let view = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        view.allowsBackForwardNavigationGestures = true

        webView = view

        if let url = URL(string: "https://www.youtube.com") {
            view.load(URLRequest(url: url))
        }

        return view
    }

    func updateUIView(
        _ uiView: WKWebView,
        context: Context
    ) {}
}
