import SwiftUI

struct ContentView: View {
    @Environment(TournamentManager.self) private var manager

    var body: some View {
        TabView {
            Tab("Startseite", systemImage: "house.fill") {
                HomeView()
            }

            Tab("Turnier", systemImage: "trophy.fill") {
                Group {
                    switch manager.phase {
                    case .lobby:
                        if manager.istBeigetreten {
                            LobbyView()
                        } else {
                            CreateTournamentView()
                        }
                    case .auslosung:
                        if manager.istGastgeber {
                            SpinWheelView()
                        } else {
                            WarteAufAuslosungView()
                        }
                    case .gruppenphase, .achtelfinale, .viertelfinale, .halbfinale, .finale:
                        TournamentView()
                    case .beendet:
                        TournamentView()
                    }
                }
            }

            Tab("Regelwerk", systemImage: "book.fill") {
                RegelwerkView()
            }

            Tab("Profil", systemImage: "person.fill") {
                ProfileView()
            }
        }
        .tint(.orange)
        .onAppear {
            NotificationService.requestPermission()
        }
    }
}

struct WarteAufAuslosungView: View {
    @Environment(TournamentManager.self) private var manager

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()
                ProgressView()
                    .scaleEffect(1.5)
                Text("Der Gastgeber lost die Teams aus...")
                    .font(.headline)
                    .foregroundStyle(.secondary)

                if !manager.teams.isEmpty {
                    Text("Teams wurden gelost!")
                        .font(.title2.bold())
                        .foregroundStyle(.orange)

                    ForEach(Array(manager.teams.enumerated()), id: \.element.id) { index, team in
                        HStack {
                            Text("Team \(index + 1):")
                                .font(.headline)
                                .foregroundStyle(.orange)
                            Text(team.anzeigeName)
                        }
                        .padding(.horizontal)
                    }
                }

                Spacer()
            }
            .navigationTitle(manager.turnierName)
        }
    }
}
