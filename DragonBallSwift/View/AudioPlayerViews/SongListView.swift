import SwiftUI

struct SongListView: View {
    let songs: SongsModel
    @State private var songsPlayer = SongsPlayerViewModel()

    var body: some View {
        NavigationStack {
            List(songs.arrayOfSongs, id: \.name) { song in
                if let url = song.url {
                    NavigationLink {
                        PlayerView(song: url, songsPlayer: songsPlayer)
                    } label: {
                        MenuRow(title: Text(song.name), artwork: song.name)
                    }
                } else {
                    VStack(alignment: .leading) {
                        MenuRow(title: Text(song.name), artwork: song.name)
                        Text("Audio no disponible").foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .navigationTitle("Canciones")
        }
    }
}

#Preview { SongListView(songs: SongsModel()) }
