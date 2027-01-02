import SwiftUI

struct MusicHomeView: View {
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("YOUR SOUND")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(2.2)
                            .foregroundStyle(.white.opacity(0.48))

                        Text("Music")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text("A dedicated space for the music you love.")
                            .font(.system(size: 14))
                            .foregroundStyle(.white.opacity(0.58))
                    }
                    .padding(.top, 46)

                    HStack(spacing: 12) {
                        Image(systemName: "waveform")
                            .font(.system(size: 27, weight: .medium))
                            .foregroundStyle(.white)
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Your listening space")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Your music library and player will live here.")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.58))
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        LinearGradient(
                            colors: [Color(white: 0.19), Color(white: 0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 20)
                    )

                    VStack(alignment: .leading, spacing: 15) {
                        sectionHeading("Your library", detail: "YOUR COLLECTION")

                        libraryRow(
                            title: "Liked music",
                            subtitle: "Songs you save",
                            symbol: "heart.fill"
                        )
                        libraryRow(
                            title: "Playlists",
                            subtitle: "Your personal collections",
                            symbol: "music.note.list"
                        )
                        libraryRow(
                            title: "Recently played",
                            subtitle: "Pick up where you left off",
                            symbol: "clock.arrow.circlepath"
                        )
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        sectionHeading("Made for your moods", detail: "DISCOVER")
                        Text("Mood-based collections and music discovery will appear here.")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.52))
                            .padding(.vertical, 8)
                    }

                    Text("Music interface preview")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.32))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                        .padding(.bottom, 30)
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func sectionHeading(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(detail)
                .font(.system(size: 9, weight: .bold))
                .tracking(1.8)
                .foregroundStyle(.white.opacity(0.38))
            Text(title)
                .font(.system(size: 21, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
        }
    }

    private func libraryRow(title: String, subtitle: String, symbol: String) -> some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.09))
                .frame(width: 48, height: 48)
                .overlay {
                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.white.opacity(0.82))
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.48))
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.32))
        }
        .padding(.vertical, 3)
    }
}
