import SwiftUI
import WebKit

struct ContentView: View {
    @State private var webView: WKWebView?
    @State private var isPiPActive = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            YouTubeWebView(
                webView: $webView,
                isPiPActive: $isPiPActive
            )
            // Keep the top safe area clear for YouTube's header and extend
            // only behind the bottom home area.
            .ignoresSafeArea(edges: .bottom)

            // Manual full-screen control. It asks the active HTML5 video
            // to enter WebKit's native full-screen presentation.
            if !isPiPActive {
                Button {
                    webView?.evaluateJavaScript("""
                    (() => {
                        const video = document.querySelector('video.html5-main-video') ||
                                      document.querySelector('video');
                        if (!video) return 'no-video';
                        if (typeof video.webkitEnterFullscreen === 'function') {
                            video.webkitEnterFullscreen();
                            return 'requested';
                        }
                        if (typeof video.requestFullscreen === 'function') {
                            video.requestFullscreen();
                            return 'requested';
                        }
                        return 'fullscreen-unavailable';
                    })();
                    """)
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(.black.opacity(0.68), in: Circle())
                        .overlay(Circle().stroke(.white.opacity(0.22), lineWidth: 1))
                }
                .accessibilityLabel("Enter video full screen")
                .padding(.top, 8)
                .padding(.trailing, 12)
            }
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
    }
}
