
import Foundation
import WebKit
import NowPlaying
import Observation
import AVFAudio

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

    // Diagnostic information
    var bridgeStatus = "Waiting for YouTube"
    var sessionStatus = "Not started"
    var systemPrimaryStatus = "Not checked"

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

    // MARK: - Lock Screen commands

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

    // MARK: - WebView connection

    func attach(to webView: WKWebView) {
        self.webView = webView
    }

    // MARK: - JavaScript messages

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

    // MARK: - Activate Now Playing session

    private func activateSessionIfNeeded() {

        guard session == nil else {
            return
        }

        sessionStatus = "Creating Now Playing session"

        let newSession = MediaSession(self)
        session = newSession

        Task { @MainActor in

            do {

                // Ensure the native audio session is configured first.
                let audioSession = AVAudioSession.sharedInstance()

                try audioSession.setCategory(
                    .playback,
                    mode: .moviePlayback
                )

                try audioSession.setActive(true)

                // First: become the application's primary session.
                try await newSession.requestToBecomeApplicationPrimary()

                print(
                    "Application Primary: \(newSession.isApplicationPrimary)"
                )

                guard newSession.isApplicationPrimary else {
                    throw NSError(
                        domain: "YouTubeFreedomBrowser",
                        code: 2,
                        userInfo: [
                            NSLocalizedDescriptionKey:
                                "Application Primary activation was not confirmed."
                        ]
                    )
                }

                // Second: request system Lock Screen priority.
                try await newSession.requestToBecomeSystemPrimary()

                systemPrimaryStatus =
                    newSession.isSystemPrimary ? "YES" : "NO"

                sessionStatus = "Now Playing activation completed"

                print("Now Playing activation completed")
                print("System Primary: \(systemPrimaryStatus)")

            } catch {

                sessionStatus =
                    "ACTIVATION FAILED: \(error.localizedDescription)"

                systemPrimaryStatus = "NO"

                print("Now Playing activation error: \(error)")
            }
        }
    }

    // MARK: - Send commands to YouTube

    private func sendCommand(_ command: String) async throws {

        guard let webView else {
            throw NSError(
                domain: "YouTubeFreedomBrowser",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "YouTube WebView is unavailable."
                ]
            )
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
