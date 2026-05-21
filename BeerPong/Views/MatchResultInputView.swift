import SwiftUI

struct MatchResultInputView: View {
    @Environment(TournamentManager.self) private var manager
    @Environment(\.dismiss) private var dismiss

    let spiel: SpielDaten
    @State private var ausgewaehlterGewinner: String?
    @State private var becherDifferenz: Int = 1
    @State private var wirdGesendet = false

    var team1: TeamDaten? { manager.teamDaten(fuerID: spiel.team1ID) }
    var team2: TeamDaten? { manager.teamDaten(fuerID: spiel.team2ID) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Tisch \(spiel.tischNummer)") {
                    Text("\(team1?.anzeigeName ?? "???") vs \(team2?.anzeigeName ?? "???")")
                        .font(.headline)
                }

                Section("Wer hat gewonnen?") {
                    if let team1 {
                        Button {
                            ausgewaehlterGewinner = team1.id
                        } label: {
                            HStack {
                                Text(team1.anzeigeName)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if ausgewaehlterGewinner == team1.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.orange)
                                        .font(.title2)
                                }
                            }
                        }
                    }

                    if let team2 {
                        Button {
                            ausgewaehlterGewinner = team2.id
                        } label: {
                            HStack {
                                Text(team2.anzeigeName)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if ausgewaehlterGewinner == team2.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.orange)
                                        .font(.title2)
                                }
                            }
                        }
                    }
                }

                Section {
                    Stepper("Becherdifferenz: \(becherDifferenz)", value: $becherDifferenz, in: 1...manager.becherProSeite)
                } header: {
                    Text("Becherdifferenz")
                } footer: {
                    Text("Wie viele Becher hatte der Gewinner noch übrig?")
                }

                Section {
                    Button {
                        guard let gewinner = ausgewaehlterGewinner else { return }
                        wirdGesendet = true
                        Task {
                            await manager.ergebnisEintragen(
                                spielID: spiel.id,
                                gewinnerTeamID: gewinner,
                                becherDifferenz: becherDifferenz
                            )
                            wirdGesendet = false
                            dismiss()
                        }
                    } label: {
                        if wirdGesendet {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            Label("Ergebnis bestätigen", systemImage: "checkmark.circle.fill")
                                .frame(maxWidth: .infinity)
                                .font(.headline)
                                .foregroundStyle(.white)
                        }
                    }
                    .listRowBackground(ausgewaehlterGewinner != nil && !wirdGesendet ? Color.orange : Color.gray)
                    .disabled(ausgewaehlterGewinner == nil || wirdGesendet)
                }
            }
            .navigationTitle("Ergebnis eintragen")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Abbrechen") { dismiss() }
                }
            }
        }
    }
}
