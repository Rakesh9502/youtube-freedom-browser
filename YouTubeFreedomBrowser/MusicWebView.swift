import SwiftUI
import WebKit

struct MusicWebView: UIViewRepresentable {
    @Binding var webView: WKWebView?

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let controller = WKUserContentController()
        if #available(iOS 27.0, *) {
            controller.add(MediaRemoteCommandManager.shared, name: "mediaBridge")
        }
        controller.addUserScript(WKUserScript(source: MediaBackgroundingScript.source, injectionTime: .atDocumentStart, forMainFrameOnly: false, in: .page))
        controller.addUserScript(WKUserScript(source: MusicTopSafeAreaScript.source, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .page))
        controller.addUserScript(WKUserScript(source: YouTubeAppPromoHidingScript.source, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .page))
        controller.addUserScript(WKUserScript(source: MusicMediaBridgeScript.source, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: .page))
        configuration.userContentController = controller

        let view = WKWebView(frame: .zero, configuration: configuration)
        view.allowsBackForwardNavigationGestures = true
        view.scrollView.contentInsetAdjustmentBehavior = .automatic
        webView = view

        if #available(iOS 27.0, *) {
            MediaRemoteCommandManager.shared.attach(to: view, expectedHost: "music.youtube.com")
        }


        if let url = URL(string: "https://music.youtube.com") {
            view.load(URLRequest(url: url))
        }
        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
