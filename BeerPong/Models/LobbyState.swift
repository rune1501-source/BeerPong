import Foundation

struct LobbyState: Codable {
    var lobbyCode: String
    var hostName: String
    var playerNames: [String]
    var tableCount: Int
    var cupsPerSide: Int
    var roundCount: Int
    var tournamentName: String

    init(hostName: String, tournamentName: String = "BeerPong Turnier") {
        self.lobbyCode = LobbyState.generateCode()
        self.hostName = hostName
        self.playerNames = [hostName]
        self.tableCount = 1
        self.cupsPerSide = 10
        self.roundCount = 3
        self.tournamentName = tournamentName
    }

    static func generateCode() -> String {
        let chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        return String((0..<6).map { _ in chars.randomElement()! })
    }

    var teamCount: Int {
        playerNames.count / 2
    }

    var hasEnoughPlayers: Bool {
        playerNames.count >= 4 && playerNames.count.isMultiple(of: 2)
    }
}
