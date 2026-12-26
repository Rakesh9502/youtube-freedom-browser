
import SwiftUI
import WebKit

struct YouTubeWebView: UIViewRepresentable {

    @Binding var webView: WKWebView?

    func makeUIView(context: Context) -> WKWebView {

        let configuration = WKWebViewConfiguration()

        // Enable inline video and Picture-in-Picture.
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        // Inject Brave-style media backgrounding script.
        let contentController = WKUserContentController()

        let mediaBackgroundingScript = WKUserScript(
            source: MediaBackgroundingScript.source,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false,
            in: .page
        )

        contentController.addUserScript(mediaBackgroundingScript)

        configuration.userContentController = contentController

        // Create the browser.
        let view = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        view.allowsBackForwardNavigationGestures = true

        webView = view

        // Open YouTube mobile website.
        if let url = URL(string: "https://m.youtube.com") {
            view.load(URLRequest(url: url))
        }

        return view
    }

    func updateUIView(
        _ uiView: WKWebView,
        context: Context
    ) {
    }
}
