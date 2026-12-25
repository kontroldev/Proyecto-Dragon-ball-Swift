import Foundation

public enum BattleColor: String, CaseIterable, Codable, Sendable {
    case red = "Rojo", yellow = "Amarillo", green = "Verde", blue = "Azul"
}

public struct BattleCard: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public let color: BattleColor?
    public let value: Int // 0...9, 10 salto, 11 reversa, 12 +2, 13 comodín, 14 +4
    public init(color: BattleColor?, value: Int) {
        self.id = UUID(); self.color = color; self.value = value
    }
    public var label: String {
        switch value {
        case 10: "Salto"
        case 11: "Reversa"
        case 12: "+2"
        case 13: "Color"
        case 14: "+4"
        default: String(value)
        }
    }
    public var character: String {
        ["GokuPeque", "Bulma", "Karin", "Chichi", "Chaoz", "Tenshinhan", "Krilin", "Puar", "drragon", "GokuPeque", "Chaoz", "Tenshinhan", "Krilin", "drragon", "drragon"][value]
    }
}

/// Autoridad de reglas independiente de la interfaz y del transporte online.
public struct BattleGame: Codable, Sendable {
    public private(set) var hands: [[BattleCard]] = [[], [], [], []]
    public private(set) var deck: [BattleCard] = []
    public private(set) var discard: [BattleCard] = []
    public private(set) var current = 0
    public private(set) var direction = 1
    public private(set) var activeColor = BattleColor.red
    public private(set) var winner: Int?
    public private(set) var message = "Tu turno"

    public private(set) var drawnCardID: UUID?
    public private(set) var undeclaredPlayer: Int?
    public private(set) var openingWild: Bool?

    public init() {
        for color in BattleColor.allCases {
            deck.append(BattleCard(color: color, value: 0))
            for value in 1...12 {
                for _ in 0..<2 { deck.append(BattleCard(color: color, value: value)) }
            }
        }
        for _ in 0..<4 {
            deck.append(BattleCard(color: nil, value: 13))
            deck.append(BattleCard(color: nil, value: 14))
        }
        deck.shuffle()
        for player in hands.indices { for _ in 0..<7 { drawOne(player) } }
        // A +4 cannot open a round. Leave it in the shuffled draw pile.
        if let index = deck.lastIndex(where: { $0.value != 14 }) {
            let first = deck.remove(at: index)
            discard = [first]
            applyOpeningCard(first)
        }
    }

    mutating func applyOpeningCard(_ first: BattleCard) {
        activeColor = first.color ?? .red
        openingWild = first.value == 13
        switch first.value {
        case 10: current = 1
        case 11:
            direction = -1
            current = hands.count - 1
        case 12:
            drawOne(0)
            drawOne(0)
            current = 1
        default: break
        }
        message = first.value == 13 ? "Elige el color inicial" : "Empieza el jugador \(current + 1)"
    }

    @discardableResult
    public mutating func chooseOpeningColor(_ color: BattleColor, player: Int) -> Bool {
        guard openingWild == true, current == player, winner == nil else { return false }
        openingWild = false
        activeColor = color
        message = "Color elegido: \(color.rawValue)"
        return true
    }

    public func canPlay(_ card: BattleCard, player: Int) -> Bool {
        guard winner == nil, hands.indices.contains(player), player == current,
              openingWild != true, drawnCardID == nil || drawnCardID == card.id,
              hands[player].contains(card) else { return false }
        if card.value == 14 {
            return !hands[player].contains { $0.color == activeColor }
        }
        return card.color == nil || card.color == activeColor || card.value == discard.last?.value
    }

    @discardableResult
    public mutating func play(_ card: BattleCard, player: Int, chosenColor: BattleColor? = nil) -> Bool {
        guard canPlay(card, player: player), let color = card.color ?? chosenColor,
              let index = hands[player].firstIndex(of: card) else { return false }
        hands[player].remove(at: index); discard.append(card)
        activeColor = color
        drawnCardID = nil
        undeclaredPlayer = hands[player].count == 1 ? player : nil
        message = "\(player == 0 ? "Tú" : "Rival \(player)"): \(card.label)"
        if hands[player].isEmpty { winner = player }
        if hands[player].count == 1 { message += " · ¡Una carta!" }
        if card.value == 11 { direction *= -1 }
        advance()
        if card.value == 12 || card.value == 14 {
            for _ in 0..<(card.value == 12 ? 2 : 4) { drawOne(current) }
            advance()
        } else if card.value == 10 { advance() }
        return true
    }

    @discardableResult
    public mutating func draw(player: Int) -> Bool {
        guard winner == nil, current == player, drawnCardID == nil, openingWild != true else { return false }
        undeclaredPlayer = nil
        let count = hands[player].count
        drawOne(player)
        if hands[player].count > count, let card = hands[player].last, canPlay(card, player: player) {
            drawnCardID = card.id
            message = "Juega la carta robada o pasa"
        } else {
            message = "Jugador \(player + 1) pasa"
            advance()
        }
        return true
    }

    @discardableResult
    public mutating func pass(player: Int) -> Bool {
        guard winner == nil, current == player, drawnCardID != nil else { return false }
        drawnCardID = nil
        message = "Jugador \(player + 1) pasa"
        advance()
        return true
    }

    // The first declaration or challenge before the next play or draw wins.
    @discardableResult
    public mutating func announce(player: Int) -> Bool {
        guard let target = undeclaredPlayer, hands.indices.contains(player), winner == nil else { return false }
        undeclaredPlayer = nil
        if target != player {
            drawOne(target)
            drawOne(target)
            message = "Jugador \(target + 1) roba dos por no avisar"
        } else {
            message = "Jugador \(player + 1) · ¡Una carta!"
        }
        return true
    }

    public mutating func botTurn() {
        guard current != 0, winner == nil else { return }
        let player = current
        if undeclaredPlayer != nil { announce(player: player) }
        if openingWild == true { chooseOpeningColor(.red, player: player) }
        let playable = hands[player].filter { canPlay($0, player: player) }
        if let card = playable.sorted(by: { ($0.color != nil ? 100 : 0) + $0.value > ($1.color != nil ? 100 : 0) + $1.value }).first {
            let color = BattleColor.allCases.max { a, b in
                hands[player].filter { $0.color == a }.count < hands[player].filter { $0.color == b }.count
            } ?? .red
            play(card, player: player, chosenColor: color)
            if undeclaredPlayer == player { announce(player: player) }
        } else {
            draw(player: player)
        }
    }

    private mutating func advance() { current = (current + direction + hands.count) % hands.count }
    private mutating func drawOne(_ player: Int) {
        if deck.isEmpty, discard.count > 1 {
            let top = discard.removeLast(); deck = discard.shuffled(); discard = [top]
        }
        if let card = deck.popLast() { hands[player].append(card) }
    }
}
