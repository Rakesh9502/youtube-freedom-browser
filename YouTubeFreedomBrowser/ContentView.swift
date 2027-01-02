import SwiftUI
import WebKit

struct ContentView: View {
    @State private var webView: WKWebView?
    @AppStorage("youtubeFreedom.destination") private var destination = "youtube"
    @AppStorage("youtubeFreedom.hasChosenDestination") private var hasChosenDestination = false

    private var isYouTube: Bool {
        destination == "youtube"
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // Keep the original WKWebView alive while Music is shown.
            // This avoids recreating the YouTube page or interrupting its player.
            YouTubeWebView(webView: $webView)
                .opacity(isYouTube ? 1 : 0)
                .allowsHitTesting(isYouTube)
                .accessibilityHidden(!isYouTube)
                .ignoresSafeArea(edges: .bottom)

            if !isYouTube {
                MusicHomeView()
                    .transition(.opacity)
            }

            if hasChosenDestination {
                destinationSwitcher
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.top, 5)
                    .padding(.leading, 12)
                    .zIndex(2)
            }

            if !hasChosenDestination {
                firstLaunchChooser
                    .zIndex(3)
            }
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
        .animation(.easeInOut(duration: 0.2), value: destination)
    }

    // A small menu in the top safe-area region, above YouTube's own header.
    // It is intentionally not a permanent floating control over the page.
    private var destinationSwitcher: some View {
        Menu {
            Button {
                destination = "youtube"
            } label: {
                Label("YouTube", systemImage: "play.rectangle")
            }

            Button {
                destination = "music"
            } label: {
                Label("Music", systemImage: "music.note")
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 12, weight: .semibold))
                Text(isYouTube ? "YouTube" : "Music")
                    .font(.system(size: 12, weight: .semibold))
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
        }
        .accessibilityLabel("Switch between YouTube and Music")
    }

    private var firstLaunchChooser: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 26) {
                VStack(spacing: 8) {
                    Image(systemName: "play.rectangle.fill")
                        .font(.system(size: 38, weight: .medium))
                        .foregroundStyle(.white)
                    Text("YouTube Freedom")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Where would you like to go?")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.62))
                }

                VStack(spacing: 12) {
                    destinationChoice(
                        title: "YouTube",
                        subtitle: "Videos, Shorts and subscriptions",
                        symbol: "play.rectangle.fill",
                        accent: Color(red: 1.0, green: 0.20, blue: 0.20)
                    ) {
                        choose("youtube")
                    }

                    destinationChoice(
                        title: "Music",
                        subtitle: "Your music space and playlists",
                        symbol: "music.note",
                        accent: .white
                    ) {
                        choose("music")
                    }
                }
                .frame(maxWidth: 420)
            }
            .padding(24)
        }
    }

    private func destinationChoice(
        title: String,
        subtitle: String,
        symbol: String,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 15) {
                Image(systemName: symbol)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(accent)
                    .frame(width: 42)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.58))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.45))
            }
            .padding(17)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.075), in: RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }

    private func choose(_ value: String) {
        destination = value
        hasChosenDestination = true
    }
}
