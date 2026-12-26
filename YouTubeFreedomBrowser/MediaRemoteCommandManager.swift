
import Foundation
import MediaPlayer
import WebKit

final class MediaRemoteCommandManager: NSObject, WKScriptMessageHandler {

    static let shared = MediaRemoteCommandManager()

    weak var webView: WKWebView?

    private var videoTitle = "YouTube"
    private var duration: Double = 0
    private var currentTime: Double = 0
    private var isPlaying = false

    private var hasNext = false
    private var hasPrevious = false

    private override init() {
        super.init()
        configureRemoteCommands()
    }

    // Connect the native media controls to our browser.
    func attach(to webView: WKWebView) {
        self.webView = webView
    }

    // Receive video information from JavaScript.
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

        if let title = data["title"] as? String,
           !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            videoTitle = title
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

        updateNowPlayingInfo()
        updateCommandAvailability()
    }

    // Configure Apple's lock-screen commands.
    private func configureRemoteCommands() {

        let center = MPRemoteCommandCenter.shared()

        center.playCommand.isEnabled = true
        center.pauseCommand.isEnabled = true
        center.togglePlayPauseCommand.isEnabled = true

        center.nextTrackCommand.isEnabled = false
        center.previousTrackCommand.isEnabled = false

        // Disable 10-second skip commands.
        center.skipForwardCommand.isEnabled = false
        center.skipBackwardCommand.isEnabled = false
        center.seekForwardCommand.isEnabled = false
        center.seekBackwardCommand.isEnabled = false

        center.playCommand.addTarget { [weak self] _ in
            self?.sendCommand("play") ?? .commandFailed
        }

        center.pauseCommand.addTarget { [weak self] _ in
            self?.sendCommand("pause") ?? .commandFailed
        }

        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.sendCommand("toggle") ?? .commandFailed
        }

        center.nextTrackCommand.addTarget { [weak self] _ in
            self?.sendCommand("next") ?? .commandFailed
        }

        center.previousTrackCommand.addTarget { [weak self] _ in
            self?.sendCommand("previous") ?? .commandFailed
        }
    }

    // Show Next and Previous only when YouTube exposes those actions.
    private func updateCommandAvailability() {

        let center = MPRemoteCommandCenter.shared()

        center.nextTrackCommand.isEnabled = hasNext
        center.previousTrackCommand.isEnabled = hasPrevious

        center.skipForwardCommand.isEnabled = false
        center.skipBackwardCommand.isEnabled = false
        center.seekForwardCommand.isEnabled = false
        center.seekBackwardCommand.isEnabled = false
    }

    // Send a command to the YouTube player.
    private func sendCommand(
        _ command: String
    ) -> MPRemoteCommandHandlerStatus {

        guard let webView = webView else {
            return .commandFailed
        }

        let script = """
        if (window.__youtubeFreedomRemote &&
            typeof window.__youtubeFreedomRemote.\(command) === "function") {
            window.__youtubeFreedomRemote.\(command)();
        }
        """

        webView.evaluateJavaScript(script) { _, error in
            if let error = error {
                print("Media command error: \(error)")
            }
        }

        return .success
    }

    // Publish video information to the iPhone lock screen.
    private func updateNowPlayingInfo() {

        var info: [String: Any] = [
            MPMediaItemPropertyTitle: videoTitle,
            MPMediaItemPropertyArtist: "YouTube",
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]

        if duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }

        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
