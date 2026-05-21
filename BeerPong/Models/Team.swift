import Foundation

struct Team: Identifiable, Codable, Hashable {
    let id: UUID
    var player1Name: String
    var player2Name: String
    var wins: Int
    var losses: Int
    var cupDifferential: Int
    var points: Double
    var opponents: [UUID]

    init(player1Name: String, player2Name: String) {
        self.id = UUID()
        self.player1Name = player1Name
        self.player2Name = player2Name
        self.wins = 0
        self.losses = 0
        self.cupDifferential = 0
        self.points = 0
        self.opponents = []
    }

    var displayName: String {
        "\(player1Name) & \(player2Name)"
    }

    var buchholzScore: Double {
        points
    }
}
