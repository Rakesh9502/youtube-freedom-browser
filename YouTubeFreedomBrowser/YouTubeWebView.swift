
import SwiftUI
import WebKit

struct YouTubeWebView: UIViewRepresentable {

    @Binding var webView: WKWebView?

    func makeUIView(context: Context) -> WKWebView {

        let configuration = WKWebViewConfiguration()

        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let contentController = WKUserContentController()

        // Register native Now Playing bridge on iOS 27+.
        if #available(iOS 27.0, *) {
            contentController.add(
                MediaRemoteCommandManager.shared,
                name: "mediaBridge"
            )
        }

        // Preserve Brave-style background playback.
        let backgroundScript = WKUserScript(
            source: MediaBackgroundingScript.source,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false,
            in: .page
        )

        contentController.addUserScript(backgroundScript)

        // Inject YouTube media bridge.
        let mediaBridgeScript = WKUserScript(
            source: YouTubeMediaBridgeScript.source,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true,
            in: .page
        )

        contentController.addUserScript(mediaBridgeScript)

        configuration.userContentController = contentController

        let view = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        view.allowsBackForwardNavigationGestures = true

        if #available(iOS 27.0, *) {
            MediaRemoteCommandManager.shared.attach(to: view)
        }

        webView = view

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
