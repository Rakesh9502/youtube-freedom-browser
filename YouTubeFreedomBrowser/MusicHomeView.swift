import SwiftUI
import WebKit

struct MusicHomeView: View {
    let webView: WKWebView?
    let onOpenYouTube: () -> Void
    @State private var commandStatus = "Open a YouTube song or video, then use these controls."

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 26) {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("YOUR SOUND").font(.system(size: 10, weight: .bold)).tracking(2.1).foregroundStyle(.white.opacity(0.45))
                            Text("Music").font(.system(size: 36, weight: .bold, design: .rounded)).foregroundStyle(.white)
                        }
                        Spacer()
                        Button(action: onOpenYouTube) {
                            Label("YouTube", systemImage: "play.rectangle")
                                .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                                .padding(.horizontal, 13).padding(.vertical, 10)
                                .background(Color.white.opacity(0.10), in: Capsule())
                        }
                    }
                    .padding(.top, 42)

                    VStack(alignment: .leading, spacing: 16) {
                        Label("Now Playing", systemImage: "waveform")
                            .font(.system(size: 19, weight: .semibold, design: .rounded)).foregroundStyle(.white)
                        Text("Controls send commands to the YouTube player kept open in the background.")
                            .font(.system(size: 13)).foregroundStyle(.white.opacity(0.58))
                        HStack(spacing: 0) {
                            transport("backward.end.fill", title: "Previous") { send("previous") }
                            Spacer()
                            transport("play.fill", title: "Play") { send("play") }
                            Spacer()
                            transport("pause.fill", title: "Pause") { send("pause") }
                            Spacer()
                            transport("forward.end.fill", title: "Next") { send("next") }
                        }
                        Text(commandStatus).font(.system(size: 11)).foregroundStyle(.white.opacity(0.52))
                    }
                    .padding(20)
                    .background(LinearGradient(colors: [Color(white: 0.19), Color(white: 0.075)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.08), lineWidth: 1))

                    VStack(alignment: .leading, spacing: 15) {
                        section("Your library", detail: "YOUR COLLECTION")
                        libraryRow("Liked music", subtitle: "Songs you save", symbol: "heart.fill")
                        libraryRow("Playlists", subtitle: "Your personal collections", symbol: "music.note.list")
                        libraryRow("Recently played", subtitle: "Pick up where you left off", symbol: "clock.arrow.circlepath")
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        section("Made for your moods", detail: "DISCOVER")
                        Text("Mood-based collections and music discovery can be added next.")
                            .font(.system(size: 13)).foregroundStyle(.white.opacity(0.52))
                    }
                    .padding(.bottom, 32)
                }
                .padding(.horizontal, 22)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func send(_ command: String) {
        guard let webView else {
            commandStatus = "YouTube player unavailable. Return to YouTube and load a video."
            return
        }
        let js = """
        (() => {
          const remote = window.__youtubeFreedomRemote;
          if (!remote || typeof remote.\\(command) !== "function") return "notReady";
          remote.\\(command)();
          return "sent";
        })();
        """
        webView.evaluateJavaScript(js) { result, error in
            DispatchQueue.main.async {
                if let error { commandStatus = "Command error: \\(error.localizedDescription)" }
                else if (result as? String) == "notReady" { commandStatus = "Player not ready. Open a YouTube video first." }
                else { commandStatus = "\\(command.capitalized) command sent." }
            }
        }
    }

    private func transport(_ symbol: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: symbol).font(.system(size: 20, weight: .semibold)).frame(width: 48, height: 48).background(Color.white.opacity(0.10), in: Circle())
                Text(title).font(.system(size: 11, weight: .medium))
            }.foregroundStyle(.white)
        }.buttonStyle(.plain)
    }

    private func section(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(detail).font(.system(size: 9, weight: .bold)).tracking(1.8).foregroundStyle(.white.opacity(0.38))
            Text(title).font(.system(size: 21, weight: .semibold, design: .rounded)).foregroundStyle(.white)
        }
    }

    private func libraryRow(_ title: String, subtitle: String, symbol: String) -> some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.09)).frame(width: 48, height: 48)
                .overlay { Image(systemName: symbol).font(.system(size: 18, weight: .medium)).foregroundStyle(.white.opacity(0.82)) }
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                Text(subtitle).font(.system(size: 12)).foregroundStyle(.white.opacity(0.48))
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.32))
        }.padding(.vertical, 3)
    }
}
