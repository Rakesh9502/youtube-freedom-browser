
import SwiftUI
import AVFAudio

@main
struct YouTubeFreedomBrowserApp: App {

    init() {
        configureAudioSession()
    }

    func configureAudioSession() {
        let audioSession = AVAudioSession.sharedInstance()

        do {
            try audioSession.setCategory(
                .playback,
                mode: .moviePlayback
            )

            try audioSession.setActive(true)

            print("Background audio session enabled")

        } catch {
            print("Audio session error: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
