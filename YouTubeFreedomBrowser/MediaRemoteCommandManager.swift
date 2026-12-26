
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

    let id = "com.rakesh9502.youtube-freedom-browser"

    @ObservationIgnored
    weak var webView: WKWebView?

    @ObservationIgnored
    private var session: MediaSession<MediaRemoteCommandManager>?

    var videoID = ""
    var videoTitle = "YouTube"
    var duration: TimeInterval = 0
    var currentTime: TimeInterval = 0
    var isPlaying = false

    var hasNext = false
    var hasPrevious = false

    // Diagnostic information for our next test.
    var bridgeStatus = "Waiting for YouTube"
    var sessionStatus = "Not started"
    var systemPrimaryStatus = "Not checked"

    private override init() {
        super.init()
    }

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

    var playbackSnapshot: MediaPlaybackSnapshot? {

        guard duration > 0 else {
            return nil
        }

        return MediaPlaybackSnapshot(
            state: isPlaying ? .playing(rate: 1.0) : .paused,
            elapsedTime: currentTime,
            timestamp: .now
        )
    }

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
            },

            .previous { [weak self] in
                guard let self else { return }
                try await self.sendCommand("previous")
            }
        ]
    }

    func attach(to webView: WKWebView) {
        self.webView = webView
    }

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

        bridgeStatus = "Connected: \(videoTitle)"

        if duration > 0 {
            activateSessionIfNeeded()
        }
    }

    private func activateSessionIfNeeded() {

        guard session == nil else {
            return
        }

        sessionStatus = "Creating Now Playing session"

        let newSession = MediaSession(self)
        session = newSession

        Task { @MainActor in

            do {
                try await newSession.requestToBecomeSystemPrimary()

                systemPrimaryStatus =
                    newSession.isSystemPrimary ? "YES" : "NO"

                sessionStatus = "System primary request completed"

                print("NOW PLAYING: \(sessionStatus)")
                print("SYSTEM PRIMARY: \(systemPrimaryStatus)")

            } catch {

                sessionStatus = "ACTIVATION FAILED: \(error.localizedDescription)"
                systemPrimaryStatus = "NO"

                print("NOW PLAYING ERROR: \(error)")
            }
        }
    }

    private func sendCommand(_ command: String) async throws {

        guard let webView else {
            throw NSError(
                domain: "YouTubeFreedomBrowser",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey: "WebView is unavailable"
                ]
            )
        }

        let script = """
        if (
            window.__youtubeFreedomRemote &&
            typeof window.__youtubeFreedomRemote.\(command) === "function"
        ) {
            window.__youtubeFreedomRemote.\(command)();
        }
        """

        _ = try await webView.evaluateJavaScript(script)
    }
}
