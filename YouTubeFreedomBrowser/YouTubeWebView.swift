import SwiftUI
import WebKit

struct YouTubeWebView: UIViewRepresentable {

    @Binding var webView: WKWebView?

    func makeUIView(context: Context) -> WKWebView {

        let configuration = WKWebViewConfiguration()

        // Preserve the playback features that are already working.
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let contentController = WKUserContentController()

        // Native Now Playing bridge (iOS 27+).
        if #available(iOS 27.0, *) {
            contentController.add(
                MediaRemoteCommandManager.shared,
                name: "mediaBridge"
            )
        }

        // Keep the known-good Brave-style background media workaround.
        let backgroundScript = WKUserScript(
            source: MediaBackgroundingScript.source,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false,
            in: .page
        )
        contentController.addUserScript(backgroundScript)

        // Temporarily disable the Open App promo hider to test whether
        // it is affecting YouTube's native header. Playback scripts remain unchanged.
        // Hide only YouTube's "Open App" promotional CTA.
        let appPromoScript = WKUserScript(
            source: YouTubeAppPromoHidingScript.source,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true,
            in: .page
        )
        contentController.addUserScript(appPromoScript)

        // Keep the existing YouTube media bridge unchanged.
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

        // Keep m.youtube.com: switching to youtube.com does not guarantee
        // removal of YouTube's own Open App prompt and can change mobile UX.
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
