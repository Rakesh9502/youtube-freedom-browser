
import SwiftUI
import WebKit
import Observation

struct ContentView: View {

    @State private var address = "https://m.youtube.com"
    @State private var webView: WKWebView?

    var body: some View {

        VStack(spacing: 0) {

            // Address bar
            HStack {
                TextField("Enter website", text: $address)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .onSubmit {
                        openWebsite()
                    }

                Button(action: openWebsite) {
                    Image(systemName: "arrow.right")
                }
            }
            .padding(10)
            .background(Color.gray.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .padding(8)

            // Browser
            YouTubeWebView(webView: $webView)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Now Playing diagnostics
            if #available(iOS 27.0, *) {
                MediaDiagnosticsPanel(
                    manager: MediaRemoteCommandManager.shared
                )
            }

            // Navigation toolbar
            HStack {

                Button {
                    webView?.goBack()
                } label: {
                    Image(systemName: "chevron.left")
                }

                Spacer()

                Button {
                    webView?.goForward()
                } label: {
                    Image(systemName: "chevron.right")
                }

                Spacer()

                Button {
                    webView?.reload()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }

                Spacer()

                Button {
                    address = "https://m.youtube.com"
                    openWebsite()
                } label: {
                    Image(systemName: "house")
                }
            }
            .font(.title3)
            .padding()
        }
    }

    private func openWebsite() {

        var text = address.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        if !text.contains("://") {
            text = "https://" + text
        }

        if let url = URL(string: text),
           let scheme = url.scheme,
           ["http", "https"].contains(scheme),
           let webView = webView {

            webView.load(URLRequest(url: url))
        }
    }
}

@available(iOS 27.0, *)
private struct MediaDiagnosticsPanel: View {

    @Bindable var manager: MediaRemoteCommandManager

    var body: some View {

        VStack(alignment: .leading, spacing: 5) {

            Text("MEDIA SESSION DIAGNOSTICS")
                .font(.caption)
                .fontWeight(.bold)

            Text("Bridge: \(manager.bridgeStatus)")
                .font(.caption)

            Text("Session: \(manager.sessionStatus)")
                .font(.caption)

            Text("System Primary: \(manager.systemPrimaryStatus)")
                .font(.caption)

            Text("Video: \(manager.videoTitle)")
                .font(.caption)
                .lineLimit(1)

            Text("Video ID: \(manager.videoID)")
                .font(.caption2)
                .lineLimit(1)

            Text(
                "Previous: \(manager.hasPrevious ? "YES" : "NO")  |  Next: \(manager.hasNext ? "YES" : "NO")"
            )
            .font(.caption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.gray.opacity(0.15))
    }
}
