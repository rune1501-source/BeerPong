import Foundation

struct Match: Identifiable, Codable {
    let id: UUID
    var team1Id: UUID
    var team2Id: UUID
    var winnerId: UUID?
    var cupDifference: Int
    var round: Int
    var tableNumber: Int
    var isCompleted: Bool

    init(team1Id: UUID, team2Id: UUID, round: Int, tableNumber: Int) {
        self.id = UUID()
        self.team1Id = team1Id
        self.team2Id = team2Id
        self.winnerId = nil
        self.cupDifference = 0
        self.round = round
        self.tableNumber = tableNumber
        self.isCompleted = false
    }

    var loserId: UUID? {
        guard let winnerId else { return nil }
        return winnerId == team1Id ? team2Id : team1Id
    }
}
