import SwiftUI

@main
struct BeerPongApp: App {
    @State private var tournamentManager = TournamentManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(tournamentManager)
        }
    }
}
