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

        // Apply edge-to-edge safe-area handling to YouTube and YouTube Music.
        // This is a layout-only script; it does not touch media playback.
        let safeAreaScript = WKUserScript(
            source: SafeAreaLayoutScript.source,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true,
            in: .page
        )
        contentController.addUserScript(safeAreaScript)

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

        // The WebView fills the physical screen. The webpage uses CSS
        // safe-area insets to keep its header and bottom tabs unobstructed.
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.scrollView.contentInset = .zero
        view.scrollView.scrollIndicatorInsets = .zero
        view.backgroundColor = .black
        view.isOpaque = false
        view.scrollView.backgroundColor = .black

        view.allowsBackForwardNavigationGestures = true

        if #available(iOS 27.0, *) {
            MediaRemoteCommandManager.shared.attach(to: view)
        }

        webView = view

        // Compile and install the conservative third-party content rules
        // before the first navigation. If compilation fails, YouTube still loads.
        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: AdBlockingContentRules.identifier,
            encodedContentRuleList: AdBlockingContentRules.encoded
        ) { ruleList, error in
            if let ruleList {
                contentController.add(ruleList)
            } else if let error {
                print("Content blocker unavailable: \(error.localizedDescription)")
            }

            DispatchQueue.main.async {
                guard view.url == nil,
                      let url = URL(string: "https://m.youtube.com") else {
                    return
                }
                view.load(URLRequest(url: url))
            }
        }

        return view
    }

    func updateUIView(
        _ uiView: WKWebView,
        context: Context
    ) {
    }
}
