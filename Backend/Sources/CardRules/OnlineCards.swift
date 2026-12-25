import Foundation

public struct CardRoomState: Codable, Sendable {
    public let code: String
    public let players: Int
    public let seat: Int
    public let version: Int
    public let started: Bool
    public let hand: [BattleCard]
    public let counts: [Int]
    public let top: BattleCard?
    public let color: BattleColor?
    public let current: Int?
    public let winner: Int?
    public let playable: [UUID]
    public let message: String
    public let canPass: Bool?
    public let openingWild: Bool?
    public let undeclaredPlayer: Int?
    public let direction: Int?
    public init(code: String, players: Int, seat: Int, version: Int, game: BattleGame?) {
        self.code = code; self.players = players; self.seat = seat; self.version = version
        started = game != nil; hand = game?.hands[seat] ?? []
        counts = game?.hands.map(\.count) ?? []; top = game?.discard.last
        color = game?.activeColor; current = game?.current; winner = game?.winner
        playable = game.map { game in
            game.hands[seat].filter { game.canPlay($0, player: seat) }.map(\.id)
        } ?? []
        canPass = game?.current == seat && game?.drawnCardID != nil
        openingWild = game?.openingWild
        undeclaredPlayer = game?.undeclaredPlayer
        direction = game?.direction
        if let game {
            if game.drawnCardID != nil && game.current != seat {
                message = "Jugador \(game.current + 1) ha robado"
            } else {
                var text = game.message.replacingOccurrences(of: "Tú:", with: "Jugador 1:")
                for index in 1..<game.hands.count {
                    text = text.replacingOccurrences(of: "Rival \(index):", with: "Jugador \(index + 1):")
                }
                message = text
            }
        } else {
            message = "En espera de cuatro jugadores"
        }
    }
}

public struct CardRoomAction: Codable, Sendable {
    public let version: Int
    public let cardID: UUID?
    public let color: BattleColor?
    public let draw: Bool
    public let pass: Bool?
    public let announce: Bool?
    public init(version: Int, cardID: UUID? = nil, color: BattleColor? = nil, draw: Bool = false,
                pass: Bool = false, announce: Bool = false) {
        self.pass = pass
        self.announce = announce
        self.version = version; self.cardID = cardID; self.color = color; self.draw = draw
    }
}
