import SwiftUI
import WebKit

struct ContentView: View {
    @State private var webView: WKWebView?
    @State private var showingSettings = false
    @State private var sleepTimerTask: Task<Void, Never>?
    @State private var selectedSleepMinutes = 30
    @State private var sleepTimerEndDate: Date?
    @State private var sleepTimerLabel = "Off"

    private let sleepOptions = [15, 30, 45, 60, 90, 120]

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            YouTubeWebView(webView: $webView)
                .ignoresSafeArea()

            // Small native settings shortcut; the YouTube player remains full-screen.
            Button {
                showingSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(.black.opacity(0.68), in: Circle())
                    .overlay(Circle().stroke(.white.opacity(0.14), lineWidth: 1))
            }
            .accessibilityLabel("YouTube settings")
            .padding(.top, 12)
            .padding(.trailing, 14)
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showingSettings) {
            settingsSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .preferredColorScheme(.dark)
        }
        .onDisappear {
            sleepTimerTask?.cancel()
        }
    }

    private var settingsSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Playback")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Text("Quick controls for your YouTube experience.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.58))
                }

                VStack(alignment: .leading, spacing: 12) {
                    Label("Sleep timer", systemImage: "moon.zzz.fill")
                        .font(.headline)
                        .foregroundStyle(.white)

                    Text(sleepTimerEndDate == nil
                         ? "Pause the video automatically after a set time."
                         : "Timer active · \(sleepTimerLabel) remaining")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.62))

                    Picker("Timer duration", selection: $selectedSleepMinutes) {
                        ForEach(sleepOptions, id: \.self) { minutes in
                            Text("\(minutes) minutes").tag(minutes)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))

                    HStack(spacing: 10) {
                        Button {
                            startSleepTimer(minutes: selectedSleepMinutes)
                        } label: {
                            Text("Start timer")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Color.red, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.white)
                        }

                        if sleepTimerEndDate != nil {
                            Button {
                                cancelSleepTimer()
                            } label: {
                                Text("Cancel")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                }
                .padding(16)
                .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 18))

                Spacer(minLength: 0)
            }
            .padding(20)
            .background(Color(red: 0.055, green: 0.055, blue: 0.065).ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { showingSettings = false }
                        .tint(.white)
                }
            }
        }
    }

    private func startSleepTimer(minutes: Int) {
        sleepTimerTask?.cancel()
        let seconds = max(1, minutes * 60)
        sleepTimerEndDate = Date().addingTimeInterval(TimeInterval(seconds))
        sleepTimerLabel = "\(minutes) min"

        sleepTimerTask = Task {
            do {
                try await Task.sleep(for: .seconds(seconds))
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    webView?.evaluateJavaScript("""
                        (() => {
                            const video = document.querySelector('video');
                            if (video) video.pause();
                            const player = document.getElementById('movie_player');
                            if (player && typeof player.pauseVideo === 'function') {
                                player.pauseVideo();
                            }
                        })();
                        """)
                    sleepTimerEndDate = nil
                    sleepTimerLabel = "Off"
                    sleepTimerTask = nil
                }
            } catch {
                // Timer was cancelled by the user.
            }
        }
    }

    private func cancelSleepTimer() {
        sleepTimerTask?.cancel()
        sleepTimerTask = nil
        sleepTimerEndDate = nil
        sleepTimerLabel = "Off"
    }
}
