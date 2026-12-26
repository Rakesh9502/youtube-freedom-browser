
import SwiftUI
import WebKit

struct YouTubeWebView: UIViewRepresentable {

    @Binding var webView: WKWebView?

    func makeUIView(context: Context) -> WKWebView {

        let configuration = WKWebViewConfiguration()

        // Video playback settings.
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        // JavaScript communication and injection.
        let contentController = WKUserContentController()

        // Connect JavaScript messages to native iOS.
        contentController.add(
            MediaRemoteCommandManager.shared,
            name: "mediaBridge"
        )

        // Brave-style background playback script.
        let backgroundScript = WKUserScript(
            source: MediaBackgroundingScript.source,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false,
            in: .page
        )

        contentController.addUserScript(backgroundScript)

        // YouTube media controls bridge.
        let mediaBridgeScript = WKUserScript(
            source: YouTubeMediaBridgeScript.source,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true,
            in: .page
        )

        contentController.addUserScript(mediaBridgeScript)

        configuration.userContentController = contentController

        // Create browser.
        let view = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        view.allowsBackForwardNavigationGestures = true

        // Attach native media command manager.
        MediaRemoteCommandManager.shared.attach(to: view)

        webView = view

        // Load YouTube mobile website.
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
