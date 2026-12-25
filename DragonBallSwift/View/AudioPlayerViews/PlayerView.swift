import MediaPlayer
import SwiftUI

private struct VolumeView: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView { MPVolumeView() }
    func updateUIView(_ view: MPVolumeView, context: Context) {}
}

struct PlayerView: View {
    let song: URL
    let songsPlayer: SongsPlayerViewModel

    var body: some View {
        let title = (songsPlayer.currentSong ?? song).deletingPathExtension().lastPathComponent
        ScrollView {
            VStack(spacing: 24) {
                Image(decorative: title)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 340)
                    .clipShape(.rect(cornerRadius: 16))
                Text(title)
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                PlaybackProgress(player: songsPlayer)
                HStack(spacing: 24) {
                    Button("Canción anterior", systemImage: "backward.fill") {
                        songsPlayer.previousSong()
                    }
                    Button(songsPlayer.isPlaying ? "Pausar" : "Reproducir",
                           systemImage: songsPlayer.isPlaying ? "pause.fill" : "play.fill") {
                        if songsPlayer.isPlaying {
                            songsPlayer.pause()
                        } else {
                            songsPlayer.play()
                        }
                    }
                    Button("Canción siguiente", systemImage: "forward.fill") {
                        songsPlayer.nextSong()
                    }
                }
                .labelStyle(.iconOnly)
                .font(.title)
                .buttonStyle(.borderless)
                .controlSize(.extraLarge)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                VolumeView().frame(height: 44)
                if let error = songsPlayer.errorMessage { Text(error) }
            }
            .frame(maxWidth: 480)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let index = songsPlayer.songs.firstIndex(of: song) {
                songsPlayer.currentSongIndex = index
            }
            songsPlayer.play(withURL: song)
        }
        .onDisappear { songsPlayer.stop() }
    }
}

private struct PlaybackProgress: View {
    let player: SongsPlayerViewModel

    var body: some View {
        VStack {
            ProgressView(value: player.currentTime, total: max(1, player.duration))
                .accessibilityLabel("Progreso de reproducción")
            Text("\(player.currentTime.toTimeString()) / \(player.duration.toTimeString())")
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    if let url = Bundle.main.url(forResource: "Dragon Ball GT", withExtension: "mp3") {
        PlayerView(song: url, songsPlayer: SongsPlayerViewModel())
    }
}
