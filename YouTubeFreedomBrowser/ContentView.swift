import SwiftUI
import WebKit

struct ContentView: View {
    @State private var youtubeWebView: WKWebView?
    @State private var musicWebView: WKWebView?
    @State private var hasOpenedMusic = false
    @State private var showSwitcher = false
    @AppStorage("youtubeFreedom.destination") private var destination = "youtube"
    @AppStorage("youtubeFreedom.hasChosenDestination") private var hasChosenDestination = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()

                YouTubeWebView(webView: $youtubeWebView)
                    .opacity(destination == "youtube" ? 1 : 0)
                    .allowsHitTesting(destination == "youtube" && !showSwitcher)
                    .accessibilityHidden(destination != "youtube")
                    .ignoresSafeArea(edges: .bottom)

                if hasOpenedMusic {
                    MusicWebView(webView: $musicWebView)
                        .ignoresSafeArea(edges: [.top, .bottom])
                        .opacity(destination == "music" ? 1 : 0)
                        .allowsHitTesting(destination == "music" && !showSwitcher)
                        .accessibilityHidden(destination != "music")
                        .ignoresSafeArea(edges: .bottom)
                }

                if showSwitcher {
                    switcherOverlay
                        .zIndex(4)
                }

                if hasChosenDestination && !showSwitcher {
                    HStack {
                        Spacer()
                        Color.clear
                            .frame(width: 22)
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 18)
                                    .onEnded { value in
                                        if value.translation.width < -35 {
                                            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                                                showSwitcher = true
                                            }
                                        }
                                    }
                            )
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .allowsHitTesting(true)
                    .zIndex(2)
                }

                if !hasChosenDestination {
                    firstLaunchChooser
                        .zIndex(5)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .background(Color.black)
            .preferredColorScheme(.dark)
            .animation(.easeInOut(duration: 0.2), value: destination)
        }
        .onChange(of: destination) { newValue in
            if #available(iOS 27.0, *) {
                if newValue == "music", let musicWebView {
                    MediaRemoteCommandManager.shared.attach(to: musicWebView, expectedHost: "music.youtube.com")
                } else if let youtubeWebView {
                    MediaRemoteCommandManager.shared.attach(to: youtubeWebView, expectedHost: "m.youtube.com")
                }
            }
        }
    }

    private var switcherOverlay: some View {
        ZStack {
            Color.black.opacity(0.48)
                .ignoresSafeArea()
                .onTapGesture { showSwitcher = false }

            VStack(spacing: 12) {
                HStack {
                    Text("Switch experience")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Button { showSwitcher = false } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white.opacity(0.7))
                            .frame(width: 30, height: 30)
                            .background(Color.white.opacity(0.10), in: Circle())
                    }
                }

                switchChoice("YouTube", subtitle: "Videos, Shorts and subscriptions", symbol: "play.rectangle.fill", selected: destination == "youtube") {
                    destination = "youtube"
                    showSwitcher = false
                }

                switchChoice("Music", subtitle: "Search and play music on YouTube Music", symbol: "music.note", selected: destination == "music") {
                    hasOpenedMusic = true
                    destination = "music"
                    showSwitcher = false
                }
            }
            .padding(18)
            .background(Color(white: 0.12), in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.12), lineWidth: 1))
            .padding(.horizontal, 28)
            .transition(.scale.combined(with: .opacity))
        }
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
                    switchChoice("YouTube", subtitle: "Videos, Shorts and subscriptions", symbol: "play.rectangle.fill", selected: false) {
                        choose("youtube")
                    }
                    switchChoice("Music", subtitle: "Search and play music on YouTube Music", symbol: "music.note", selected: false) {
                        hasOpenedMusic = true
                        choose("music")
                    }
                }
                .frame(maxWidth: 420)
            }
            .padding(24)
        }
    }

    private func switchChoice(_ title: String, subtitle: String, symbol: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(title == "YouTube" ? Color(red: 1, green: 0.22, blue: 0.22) : .white)
                    .frame(width: 38)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                    Text(subtitle).font(.system(size: 11)).foregroundStyle(.white.opacity(0.56))
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.white)
                } else {
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.4))
                }
            }
            .padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.075), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.09), lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private func choose(_ value: String) {
        destination = value
        hasChosenDestination = true
    }
}
