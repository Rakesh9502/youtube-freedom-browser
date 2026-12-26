
import Foundation
import WebKit
import NowPlaying
import Observation

@available(iOS 27.0, *)
@Observable
@MainActor
final class MediaRemoteCommandManager: NSObject,
                                      WKScriptMessageHandler,
                                      MediaSessionRepresentable {

    static let shared = MediaRemoteCommandManager()

    // Unique identity for this browser's media session.
    let id = "com.rakesh9502.youtube-freedom-browser"

    // WebView is not part of the observable media state.
    @ObservationIgnored
    weak var webView: WKWebView?

    @ObservationIgnored
    private var session: MediaSession<MediaRemoteCommandManager>?

    // Media information received from YouTube.
    var videoID = ""
    var videoTitle = "YouTube"
    var duration: TimeInterval = 0
    var currentTime: TimeInterval = 0
    var isPlaying = false

    var hasNext = false
    var hasPrevious = false

    private override init() {
        super.init()
    }

    // MARK: - Now Playing content

    var content: (any MediaContentRepresentable)? {

        guard duration > 0 else {
            return nil
        }

        return GenericContent(
            id: videoID.isEmpty ? videoTitle : videoID,
            title: videoTitle,
            subtitle: "YouTube",
            type: .video,
            duration: .finite(duration),
            artwork: nil
        )
    }

    // MARK: - Playback state

    var playbackSnapshot: MediaPlaybackSnapshot? {

        guard duration > 0 else {
            return nil
        }

        return MediaPlaybackSnapshot(
            state: isPlaying
                ? .playing(rate: 1.0)
                : .paused,
            elapsedTime: currentTime,
            timestamp: .now
        )
    }

    // MARK: - Lock-screen commands

    var commands: [MediaCommand] {

        [
            .play { [weak self] in
                guard let self else { return }
                try await self.sendCommand("play")
            },

            .pause { [weak self] in
                guard let self else { return }
                try await self.sendCommand("pause")
            },

            .togglePlayPause { [weak self] in
                guard let self else { return }
                try await self.sendCommand("toggle")
            },

            .next { [weak self] in
                guard let self else { return }
                try await self.sendCommand("next")
            }
            .enabled(hasNext),

            .previous { [weak self] in
                guard let self else { return }
                try await self.sendCommand("previous")
            }
            .enabled(hasPrevious)
        ]
    }

    // MARK: - WebView connection

    func attach(to webView: WKWebView) {
        self.webView = webView
    }

    // MARK: - Receive JavaScript messages

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {

        guard message.name == "mediaBridge",
              message.frameInfo.isMainFrame,
              let data = message.body as? [String: Any] else {
            return
        }

        let host = message.frameInfo.securityOrigin.host.lowercased()

        guard host == "youtube.com" ||
              host == "www.youtube.com" ||
              host == "m.youtube.com" else {
            return
        }

        updateState(data)
    }

    private func updateState(_ data: [String: Any]) {

        if let value = data["videoID"] as? String {
            videoID = value
        }

        if let value = data["title"] as? String,
           !value.isEmpty {
            videoTitle = value
        }

        if let value = data["duration"] as? NSNumber {
            duration = max(0, value.doubleValue)
        }

        if let value = data["currentTime"] as? NSNumber {
            currentTime = max(0, value.doubleValue)
        }

        if let value = data["isPlaying"] as? Bool {
            isPlaying = value
        }

        if let value = data["hasNext"] as? Bool {
            hasNext = value
        }

        if let value = data["hasPrevious"] as? Bool {
            hasPrevious = value
        }

        if duration > 0 {
            activateSessionIfNeeded()
        }
    }

    // MARK: - Create the native Now Playing session

    private func activateSessionIfNeeded() {

        guard session == nil else {
            return
        }

        let newSession = MediaSession(self)
        session = newSession

        Task { @MainActor in

            do {
                try await newSession.requestToBecomeSystemPrimary()

                print("YouTube Now Playing session activated")

            } catch {
                print("Now Playing activation failed: \(error)")
            }
        }
    }

    // MARK: - Send commands to YouTube

    private func sendCommand(_ command: String) async throws {

        guard let webView else {
            print("YouTube WebView is unavailable")
            return
        }

        let script = """
        if (
            window.__youtubeFreedomRemote &&
            typeof window.__youtubeFreedomRemote.\(command) === "function"
        ) {
            window.__youtubeFreedomRemote.\(command)();
        } else {
            console.log("YouTube command unavailable: \(command)");
        }
        """

        _ = try await webView.evaluateJavaScript(script)
    }
}
