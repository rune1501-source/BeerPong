import SwiftUI

struct RegelwerkView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "cup.and.saucer.fill")
                            .font(.system(size: 50))
                            .foregroundStyle(.orange)
                        Text("BeerPong Regelwerk")
                            .font(.title2.bold())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
                    .listRowBackground(Color.clear)
                }

                // MARK: - Grundregeln
                Section("Grundregeln") {
                    RegelZeile(nummer: "1", text: "Zwei Teams stehen sich an einem Tisch gegenüber")
                    RegelZeile(nummer: "2", text: "Jedes Team hat Becher in Dreiecksformation aufgestellt")
                    RegelZeile(nummer: "3", text: "Abwechselnd werfen die Teams Bälle in die gegnerischen Becher")
                    RegelZeile(nummer: "4", text: "Getroffene Becher werden entfernt (und ausgetrunken)")
                    RegelZeile(nummer: "5", text: "Das Team, das zuerst alle gegnerischen Becher trifft, gewinnt")
                }

                // MARK: - Wurfregeln
                Section("Wurfregeln") {
                    RegelZeile(nummer: "→", text: "Pro Runde hat jedes Team 2 Würfe (ein Wurf pro Spieler)")
                    RegelZeile(nummer: "→", text: "Ellenbogen dürfen die Tischkante nicht überragen")
                    RegelZeile(nummer: "→", text: "Treffen beide Spieler, bekommen sie die Bälle zurück")
                    RegelZeile(nummer: "→", text: "Bouncer zählen doppelt, dürfen aber abgewehrt werden")
                }

                // MARK: - Turniermodus
                Section("Turniermodus – WM-Format") {
                    VStack(alignment: .leading, spacing: 20) {

                        // Phase 1
                        VStack(alignment: .leading, spacing: 10) {
                            PhasenHeader(nummer: "1", titel: "Gruppenphase")

                            RegelErklaerung(
                                icon: "person.3.fill",
                                titel: "Gruppen à 4 Teams",
                                text: "Die Teams werden in Gruppen mit je 4 Teams aufgeteilt."
                            )
                            RegelErklaerung(
                                icon: "arrow.triangle.2.circlepath",
                                titel: "Jeder gegen Jeden",
                                text: "In der Gruppe spielt jedes Team gegen jedes andere Team (3 Spiele pro Team)."
                            )
                            RegelErklaerung(
                                icon: "star.fill",
                                titel: "Wertung",
                                text: "Sieg = 3 Punkte. Bei Punktgleichheit entscheidet die Becherdifferenz."
                            )
                            RegelErklaerung(
                                icon: "arrow.up.circle.fill",
                                titel: "Weiterkommen",
                                text: "Die besten 2 Teams jeder Gruppe kommen in die KO-Runde."
                            )
                        }

                        Divider()

                        // Phase 2
                        VStack(alignment: .leading, spacing: 10) {
                            PhasenHeader(nummer: "2", titel: "KO-Runde")

                            RegelErklaerung(
                                icon: "bolt.circle.fill",
                                titel: "Achtelfinale, Viertelfinale, ...",
                                text: "Je nach Teamanzahl geht es mit Achtelfinale, Viertelfinale oder direkt Halbfinale weiter."
                            )
                            RegelErklaerung(
                                icon: "xmark.octagon.fill",
                                titel: "Wer verliert, fliegt raus",
                                text: "Jedes Spiel ist ein Alles-oder-Nichts-Duell. Kein zweites Chance!"
                            )
                            RegelErklaerung(
                                icon: "trophy.circle.fill",
                                titel: "Halbfinale & Finale",
                                text: "Die letzten 4 Teams spielen Halbfinale. Die Gewinner treffen sich im großen Finale."
                            )
                            RegelErklaerung(
                                icon: "medal.fill",
                                titel: "Spiel um Platz 3",
                                text: "Die beiden Halbfinal-Verlierer spielen um den dritten Platz."
                            )
                        }
                    }
                    .padding(.vertical, 4)
                }

                // MARK: - Turnierbaum Beispiel
                Section("Beispiel: 16 Teams") {
                    VStack(alignment: .leading, spacing: 6) {
                        TurnierBaumZeile(phase: "Gruppenphase", detail: "4 Gruppen à 4 Teams")
                        Image(systemName: "arrow.down")
                            .foregroundStyle(.orange)
                            .frame(maxWidth: .infinity)
                        TurnierBaumZeile(phase: "Achtelfinale", detail: "8 Teams (je 2 pro Gruppe)")
                        Image(systemName: "arrow.down")
                            .foregroundStyle(.orange)
                            .frame(maxWidth: .infinity)
                        TurnierBaumZeile(phase: "Viertelfinale", detail: "4 Teams")
                        Image(systemName: "arrow.down")
                            .foregroundStyle(.orange)
                            .frame(maxWidth: .infinity)
                        TurnierBaumZeile(phase: "Halbfinale", detail: "2 Spiele")
                        Image(systemName: "arrow.down")
                            .foregroundStyle(.orange)
                            .frame(maxWidth: .infinity)
                        TurnierBaumZeile(phase: "Finale", detail: "🏆 Der Gewinner!")
                    }
                    .padding(.vertical, 4)
                }

                // MARK: - Becherdifferenz
                Section("Ergebnis eintragen") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Nach jedem Spiel tragt ihr ein:")
                            .font(.subheadline.bold())

                        HStack(spacing: 12) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                            Text("Welches Team gewonnen hat")
                        }

                        HStack(spacing: 12) {
                            Image(systemName: "plusminus.circle.fill")
                                .foregroundStyle(.orange)
                            Text("Becherdifferenz (übrige Becher des Gewinners)")
                        }

                        Text("Beispiel: Gewinner hat noch 3 Becher → Differenz = 3")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)
                    }
                    .padding(.vertical, 4)
                }

                // MARK: - Ablauf
                Section("Ablauf im Überblick") {
                    AblaufSchritt(nummer: "1", icon: "person.3.fill", text: "Alle treten über den Lobby-Code bei")
                    AblaufSchritt(nummer: "2", icon: "dice.fill", text: "Gastgeber lost per Glücksrad die 2er-Teams")
                    AblaufSchritt(nummer: "3", icon: "rectangle.grid.2x2.fill", text: "Teams werden in Gruppen eingeteilt")
                    AblaufSchritt(nummer: "4", icon: "sportscourt.fill", text: "Gruppenphase: Jeder gegen Jeden")
                    AblaufSchritt(nummer: "5", icon: "bolt.fill", text: "KO-Runde: Achtelfinale bis Finale")
                    AblaufSchritt(nummer: "6", icon: "trophy.fill", text: "Siegerehrung! 🏆")
                }

                // MARK: - Tipps
                Section("Tipps") {
                    TippZeile(icon: "lightbulb.fill", text: "8, 12, 16 oder 20 Spieler sind ideal (Gruppen à 4)")
                    TippZeile(icon: "lightbulb.fill", text: "Spieleranzahl muss gerade sein (2er-Teams)")
                    TippZeile(icon: "lightbulb.fill", text: "Mehr Tische = schnelleres Turnier")
                    TippZeile(icon: "lightbulb.fill", text: "Jeder trägt sein Ergebnis selbst am Handy ein")
                }
            }
            .navigationTitle("Regelwerk")
        }
    }
}

// MARK: - Hilfs-Views

struct PhasenHeader: View {
    let nummer: String
    let titel: String

    var body: some View {
        HStack {
            Image(systemName: "\(nummer).circle.fill")
                .font(.title2)
                .foregroundStyle(.orange)
            Text(titel)
                .font(.headline)
        }
    }
}

struct RegelZeile: View {
    let nummer: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(nummer)
                .font(.headline)
                .foregroundStyle(.orange)
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
        }
    }
}

struct RegelErklaerung: View {
    let icon: String
    let titel: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.orange)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(titel)
                    .font(.subheadline.bold())
                Text(text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct TurnierBaumZeile: View {
    let phase: String
    let detail: String

    var body: some View {
        HStack {
            Text(phase)
                .font(.subheadline.bold())
                .foregroundStyle(.orange)
            Spacer()
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(.orange.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct AblaufSchritt: View {
    let nummer: String
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(.orange.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            Text(text)
                .font(.subheadline)
        }
    }
}

struct TippZeile: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.yellow)
            Text(text)
                .font(.subheadline)
        }
    }
}
