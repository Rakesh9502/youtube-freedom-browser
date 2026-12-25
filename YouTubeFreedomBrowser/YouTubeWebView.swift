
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

        if let url = URL(string: "https://www.youtube.com") {
            view.load(URLRequest(url: url))
        }

        return view
    }

    func updateUIView(
        _ uiView: WKWebView,
        context: Context
    ) {
    }

    // Check whether WebKit believes media is playing
    func checkPlayback(_ view: WKWebView) {

        view.requestMediaPlaybackState { state in

            switch state {

            case .playing:
                print("YOUTUBE PLAYBACK STATE: PLAYING")

            case .paused:
                print("YOUTUBE PLAYBACK STATE: PAUSED")

            case .suspended:
                print("YOUTUBE PLAYBACK STATE: SUSPENDED")

            @unknown default:
                print("YOUTUBE PLAYBACK STATE: UNKNOWN")
            }
        }
    }
}
