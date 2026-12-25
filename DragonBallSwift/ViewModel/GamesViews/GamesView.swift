import SwiftUI

private enum Game: CaseIterable, Identifiable {
    case memory, tetrix, cards, online

    var id: Self { self }

    var row: MenuRow {
        switch self {
        case .memory: MenuRow(title: Text("Memoria"), artwork: "logoDBGM")
        case .tetrix: MenuRow(title: Text("Tetrix"), artwork: "GokuTetrix")
        case .cards: MenuRow(title: Text("Cartas contra la máquina"), artwork: "GokuPeque")
        case .online: MenuRow(title: Text("Cartas online"), artwork: "Bulma")
        }
    }
}

struct GamesView: View {
    @State private var selectedGame: Game?

    var body: some View {
        NavigationStack {
            List(Game.allCases) { game in
                Button { selectedGame = game } label: { game.row }
                    .buttonStyle(.plain)
            }
            .navigationTitle("Juegos")
            .fullScreenCover(item: $selectedGame) { game in
                switch game {
                case .memory: MemoryGameView()
                case .tetrix: HomeTreixView()
                case .cards: BattleCardsView()
                case .online: BattleOnlineView()
                }
            }
        }
    }
}

#Preview { GamesView() }
