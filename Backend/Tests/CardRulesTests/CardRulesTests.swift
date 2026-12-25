import Foundation
import Testing
@testable import CardRules

struct CardRulesTests {
    private func fixture(_ first: BattleCard, other: BattleCard = BattleCard(color: .blue, value: 9)) throws -> BattleGame {
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(BattleGame())) as? [String: Any])
        json["hands"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode([[first, other], [other, other], [other, other], [other, other]]))
        json["deck"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode((0..<10).map { _ in BattleCard(color: .green, value: 3) }))
        json["discard"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode([BattleCard(color: .red, value: 5)]))
        json["openingWild"] = false
        json["current"] = 0; json["direction"] = 1; json["activeColor"] = "Rojo"
        return try JSONDecoder().decode(BattleGame.self, from: JSONSerialization.data(withJSONObject: json))
    }
    @Test(arguments: [(10, 2, 2), (11, 3, 2), (12, 2, 4), (14, 2, 6)])
    func specialCardsAndTurns(value: Int, expectedTurn: Int, expectedCards: Int) throws {
        let card = BattleCard(color: value == 14 ? nil : .red, value: value)
        var game = try fixture(card)
        let played = game.play(card, player: 0, chosenColor: .yellow)
        #expect(played)
        #expect(game.current == expectedTurn)
        #expect(game.hands[1].count == expectedCards)
        if value == 11 { #expect(game.direction == -1) }
    }

    @Test
    func illegalMovesAndWildColorDoNotChangeState() throws {
        let wild = BattleCard(color: nil, value: 14)
        var game = try fixture(wild, other: BattleCard(color: .red, value: 2))
        #expect(!game.canPlay(wild, player: 0))
        let playedWild = game.play(wild, player: 0, chosenColor: .green)
        #expect(!playedWild)
        let ordinary = game.hands[0][1]
        let playedOutOfTurn = game.play(ordinary, player: 1)
        #expect(!playedOutOfTurn)
        #expect(game.current == 0)
        let regularWild = BattleCard(color: nil, value: 13)
        game = try fixture(regularWild)
        let playedWithoutColor = game.play(regularWild, player: 0)
        #expect(!playedWithoutColor)
        let playedWithColor = game.play(regularWild, player: 0, chosenColor: .green)
        #expect(playedWithColor)
        #expect(game.activeColor == .green)
    }
    @Test
    func privateSnapshotAndPersistence() throws {
        let game = BattleGame()
        let restored = try JSONDecoder().decode(BattleGame.self, from: JSONEncoder().encode(game))
        #expect(restored.hands == game.hands)
        #expect(restored.deck == game.deck)
        let snapshot = CardRoomState(code: "1234567890", players: 4, seat: 2, version: 7, game: game)
        #expect(snapshot.hand == game.hands[2])
        let json = String(decoding: try JSONEncoder().encode(snapshot), as: UTF8.self)
        for card in game.hands[0] + game.hands[1] + game.hands[3] + game.deck {
            #expect(!json.contains(card.id.uuidString))
        }
    }
    @Test
    func hundredGamesConserveDeckAndFinish() throws {
        for _ in 0..<100 {
            var game = BattleGame()
            let openingPenalty = game.discard.last?.value == 12 ? 2 : 0
            #expect(game.hands.map(\.count) == [7 + openingPenalty, 7, 7, 7])
            #expect(game.discard.last?.value != 14)
            if game.openingWild == true { game.chooseOpeningColor(.blue, player: 0) }
            var turns = 0
            while game.winner == nil && turns < 10000 {
                if game.current == 0 {
                    if let card = game.hands[0].first(where: { game.canPlay($0, player: 0) }) {
                        let played = game.play(card, player: 0, chosenColor: .red)
                        #expect(played)
                    } else { game.draw(player: 0) }
                } else { game.botTurn() }
                let cards = game.deck + game.discard + game.hands.flatMap { $0 }
                #expect(cards.count == 108)
                #expect(Set(cards.map(\.id)).count == 108)
                turns += 1
            }
            #expect(game.winner != nil)
        }
    }

    @Test
    func drawRestrictsPlayAndAllowsPassing() throws {
        let old = BattleCard(color: .green, value: 5)
        var game = try fixture(old)
        game.draw(player: 0)
        #expect(game.current == 1)
        #expect(game.drawnCardID == nil)

        game = try fixture(old)
        game.applyOpeningCard(BattleCard(color: .green, value: 3))
        game.draw(player: 0)
        let drawn = try #require(game.hands[0].last)
        #expect(game.canPlay(drawn, player: 0))
        #expect(!game.canPlay(old, player: 0))
        let duplicate = game.draw(player: 0)
        #expect(!duplicate)
        #expect(game.hands[0].count == 3)
        var restored = try JSONDecoder().decode(BattleGame.self, from: JSONEncoder().encode(game))
        restored.pass(player: 0)
        #expect(restored.current == 1)
        #expect(restored.drawnCardID == nil)
        game.play(drawn, player: 0)
        #expect(game.discard.last == drawn)
    }

    @Test
    func declarationAndChallengeAreExclusive() throws {
        let card = BattleCard(color: .red, value: 1)
        var game = try fixture(card)
        game.play(card, player: 0)
        var challenged = game
        game.announce(player: 0)
        game.announce(player: 1)
        #expect(game.hands[0].count == 1)
        challenged.announce(player: 2)
        challenged.announce(player: 3)
        #expect(challenged.hands[0].count == 3)
        #expect(challenged.current == 1)
    }

    @Test(arguments: [12, 14])
    func closingPenalty(value: Int) throws {
        let last = BattleCard(color: value == 12 ? .red : nil, value: value)
        let original = try fixture(last)
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(original)) as? [String: Any])
        json["hands"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode([[last]] + original.hands.dropFirst()))
        var game = try JSONDecoder().decode(BattleGame.self, from: JSONSerialization.data(withJSONObject: json))
        game.play(last, player: 0, chosenColor: .blue)
        #expect(game.winner == 0)
        #expect(game.hands[1].count == (value == 12 ? 4 : 6))
    }
}
