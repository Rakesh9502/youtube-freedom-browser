import SwiftUI
import WebKit

struct YouTubeWebView: UIViewRepresentable {
    @Binding var webView: WKWebView?
    var onOpenMusic: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onOpenMusic: onOpenMusic) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let controller = WKUserContentController()
        controller.add(context.coordinator, name: "appNavigation")
        if #available(iOS 27.0, *) {
            controller.add(MediaRemoteCommandManager.shared, name: "mediaBridge")
        }
        controller.addUserScript(WKUserScript(source: MediaBackgroundingScript.source, injectionTime: .atDocumentStart, forMainFrameOnly: false, in: .page))
        controller.addUserScript(WKUserScript(source: YouTubeAppPromoHidingScript.source, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .page))
        controller.addUserScript(WKUserScript(source: YouTubeMediaBridgeScript.source, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .page))
        controller.addUserScript(WKUserScript(source: YouTubeMusicEntryScript.source, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: .page))
        configuration.userContentController = controller

        let view = WKWebView(frame: .zero, configuration: configuration)
        view.allowsBackForwardNavigationGestures = true
        if #available(iOS 27.0, *) { MediaRemoteCommandManager.shared.attach(to: view) }
        webView = view

        WKContentRuleListStore.default().compileContentRuleList(forIdentifier: AdBlockingContentRules.identifier, encodedContentRuleList: AdBlockingContentRules.encoded) { ruleList, error in
            if let ruleList { controller.add(ruleList) }
            else if let error { print("Content blocker unavailable: \\(error.localizedDescription)") }
            DispatchQueue.main.async {
                guard view.url == nil, let url = URL(string: "https://m.youtube.com") else { return }
                view.load(URLRequest(url: url))
            }
        }
        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        context.coordinator.onOpenMusic = onOpenMusic
    }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        var onOpenMusic: () -> Void
        init(onOpenMusic: @escaping () -> Void) { self.onOpenMusic = onOpenMusic }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "appNavigation", message.frameInfo.isMainFrame,
                  let action = message.body as? String, action == "openMusic" else { return }
            DispatchQueue.main.async { self.onOpenMusic() }
        }
    }
}
