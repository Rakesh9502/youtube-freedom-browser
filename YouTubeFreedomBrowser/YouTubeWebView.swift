import SwiftUI
import WebKit

enum YouTubeWebProcessPool {
    static let shared = WKProcessPool()
}

struct YouTubeWebView: UIViewRepresentable {

    @Binding var webView: WKWebView?
    @Binding var isPiPActive: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        var onPiPChanged: ((Bool) -> Void)?

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == "pipState",
                  let active = message.body as? Bool else {
                return
            }
            onPiPChanged?(active)
        }
    }

    func makeUIView(context: Context) -> WKWebView {

        let configuration = WKWebViewConfiguration()
        configuration.processPool = YouTubeWebProcessPool.shared
        configuration.websiteDataStore = .default()

        // Preserve the playback features that are already working.
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let contentController = WKUserContentController()
        context.coordinator.onPiPChanged = { active in
            DispatchQueue.main.async {
                self.isPiPActive = active
            }
        }

        // Report native WebKit PiP presentation changes to SwiftUI.
        contentController.add(context.coordinator, name: "pipState")
        let pipStateScript = WKUserScript(
            source: """
            (() => {
                const report = (video) => {
                    const active = video.webkitPresentationMode === "picture-in-picture";
                    window.webkit?.messageHandlers?.pipState?.postMessage(active);
                };
                const attach = (video) => {
                    if (video.__freedomPiPObserver) return;
                    video.__freedomPiPObserver = true;
                    video.addEventListener("webkitpresentationmodechanged", () => report(video));
                    video.addEventListener("enterpictureinpicture", () => {
                        window.webkit?.messageHandlers?.pipState?.postMessage(true);
                    });
                    video.addEventListener("leavepictureinpicture", () => {
                        window.webkit?.messageHandlers?.pipState?.postMessage(false);
                    });
                };
                document.querySelectorAll("video").forEach(attach);
                new MutationObserver(() => document.querySelectorAll("video").forEach(attach))
                    .observe(document.documentElement, { childList: true, subtree: true });
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
        contentController.addUserScript(pipStateScript)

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
