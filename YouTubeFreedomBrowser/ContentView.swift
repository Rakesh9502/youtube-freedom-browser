import SwiftUI
import WebKit

struct ContentView: View {
    @State private var address = "https://www.youtube.com"
    @State private var webView: WKWebView?

    var body: some View {
        VStack(spacing: 0) {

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

            YouTubeWebView(webView: $webView)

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
                    address = "https://www.youtube.com"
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