import Foundation
import UIKit
import WebKit
import NowPlaying
import Observation
import AVFAudio

@available(iOS 27.0, *)
@Observable
@MainActor
final class MediaRemoteCommandManager: NSObject, WKScriptMessageHandler, MediaSessionRepresentable {
    static let shared = MediaRemoteCommandManager()
    let id = "com.rakesh9502.youtube-freedom-browser"
    @ObservationIgnored weak var webView: WKWebView?
    @ObservationIgnored private var activeHost = "m.youtube.com"
    @ObservationIgnored private var session: MediaSession<MediaRemoteCommandManager>?

    var videoID = ""
    var videoTitle = "YouTube"
    var artist = "YouTube"
    var duration: TimeInterval = 0
    var currentTime: TimeInterval = 0
    var isPlaying = false
    var hasNext = false
    var hasPrevious = false
    var bridgeStatus = "Waiting for player"
    var sessionStatus = "Not started"
    var systemPrimaryStatus = "Not requested"
    var activationStage = "Waiting"

    private override init() { super.init() }

    var content: (any MediaContentRepresentable)? {
        guard duration > 0 else { return nil }
        return GenericContent(id: videoID.isEmpty ? videoTitle : videoID, title: videoTitle, subtitle: artist, type: .video, duration: .finite(duration), artwork: nil)
    }

    var playbackSnapshot: MediaPlaybackSnapshot? {
        guard duration > 0 else { return nil }
        return MediaPlaybackSnapshot(state: isPlaying ? .playing(rate: 1.0) : .paused, elapsedTime: currentTime, timestamp: .now)
    }

    var commands: [MediaCommand] {
        [
            .play { [weak self] in guard let self else { return }; try await self.sendCommand("play") },
            .pause { [weak self] in guard let self else { return }; try await self.sendCommand("pause") },
            .togglePlayPause { [weak self] in guard let self else { return }; try await self.sendCommand("toggle") },
            .next { [weak self] in guard let self else { return }; try await self.sendCommand("next") },
            .previous { [weak self] in guard let self else { return }; try await self.sendCommand("previous") }
        ]
    }

    func attach(to webView: WKWebView, expectedHost: String) {
        self.webView = webView
        activeHost = expectedHost.lowercased()
        bridgeStatus = "Waiting for \(expectedHost)"
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "mediaBridge", message.frameInfo.isMainFrame,
              let data = message.body as? [String: Any] else { return }
        guard message.frameInfo.securityOrigin.host.lowercased() == activeHost else { return }
        updateState(data)
    }

    private func updateState(_ data: [String: Any]) {
        if let value = data["videoID"] as? String { videoID = value }
        if let value = data["title"] as? String, !value.isEmpty { videoTitle = value }
        if let value = data["artist"] as? String, !value.isEmpty { artist = value }
        if let value = data["duration"] as? NSNumber { duration = max(0, value.doubleValue) }
        if let value = data["currentTime"] as? NSNumber { currentTime = max(0, value.doubleValue) }
        if let value = data["isPlaying"] as? Bool { isPlaying = value }
        if let value = data["hasNext"] as? Bool { hasNext = value }
        if let value = data["hasPrevious"] as? Bool { hasPrevious = value }
        bridgeStatus = "Connected: \(videoTitle)"
        if duration > 0 { activateSessionIfNeeded() }
    }

    private func activateSessionIfNeeded() {
        guard session == nil else { return }
        guard UIApplication.shared.applicationState == .active else {
            sessionStatus = "Waiting for foreground"
            return
        }
        sessionStatus = "Creating media session"
        activationStage = "Preparing audio"
        let newSession = MediaSession(self)
        session = newSession
        Task { @MainActor in
            do {
                let audio = AVAudioSession.sharedInstance()
                try audio.setCategory(.playback, mode: .default)
                try audio.setActive(true)
                activationStage = "Checking eligibility"
                guard newSession.canBecomeApplicationPrimary else {
                    throw NSError(domain: "YouTubeFreedomBrowser", code: 10, userInfo: [NSLocalizedDescriptionKey: "Session cannot become application primary."])
                }
                activationStage = "Requesting application primary"
                try await newSession.requestToBecomeApplicationPrimary()
                guard newSession.isApplicationPrimary else {
                    throw NSError(domain: "YouTubeFreedomBrowser", code: 11, userInfo: [NSLocalizedDescriptionKey: "Application primary status was not confirmed."])
                }
                activationStage = "Application primary confirmed"
                sessionStatus = "Now Playing successfully activated"
                systemPrimaryStatus = "Application primary confirmed"
            } catch {
                let nsError = error as NSError
                activationStage = "FAILED at: \(activationStage)"
                sessionStatus = "\(nsError.domain), code \(nsError.code): \(nsError.localizedDescription)"
                systemPrimaryStatus = "Not activated"
                print("Now Playing error: \(String(reflecting: error))")
            }
        }
    }

    private func sendCommand(_ command: String) async throws {
        guard let webView else {
            throw NSError(domain: "YouTubeFreedomBrowser", code: 1, userInfo: [NSLocalizedDescriptionKey: "Active player WebView is unavailable."])
        }
        let script = """
        if (window.__youtubeFreedomRemote && typeof window.__youtubeFreedomRemote.\(command) === "function") {
            window.__youtubeFreedomRemote.\(command)();
        }
        """
        _ = try await webView.evaluateJavaScript(script)
    }
}
