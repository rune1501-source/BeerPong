import SwiftUI

struct TournamentView: View {
    @Environment(TournamentManager.self) private var manager
    @State private var ausgewaehltesSpiel: SpielDaten?

    var body: some View {
        NavigationStack {
            List {
                // Eigenes Spiel hervorheben
                if let eigenesSpiel = manager.eigenesAktuellesSpiel, !eigenesSpiel.istAbgeschlossen {
                    eigenesSpielSection(eigenesSpiel)
                }

                if manager.phase == .beendet {
                    endergebnisSection
                } else if manager.phase == .gruppenphase {
                    gruppenphaseSection
                } else if manager.istKOPhase {
                    koPhaseSection
                }

                // Turnier verlassen
                Section {
                    Button(role: .destructive) {
                        manager.zuruecksetzen()
                    } label: {
                        Label("Turnier verlassen", systemImage: "rectangle.portrait.and.arrow.right")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle(manager.turnierName)
            .sheet(item: $ausgewaehltesSpiel) { spiel in
                MatchResultInputView(spiel: spiel)
            }
            .refreshable {
                await manager.datenAktualisieren()
            }
        }
    }

    // MARK: - Eigenes Spiel

    private func eigenesSpielSection(_ spiel: SpielDaten) -> some View {
        Section {
            VStack(spacing: 8) {
                HStack {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundStyle(.orange)
                    Text("Ihr seid dran!")
                        .font(.headline)
                        .foregroundStyle(.orange)
                }

                let t1 = manager.teamDaten(fuerID: spiel.team1ID)
                let t2 = manager.teamDaten(fuerID: spiel.team2ID)

                Text("\(t1?.anzeigeName ?? "?") vs \(t2?.anzeigeName ?? "?")")
                    .font(.subheadline)

                HStack {
                    Text("Tisch \(spiel.tischNummer)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if spiel.phase != "gruppenphase" {
                        Text("•")
                            .foregroundStyle(.secondary)
                        Text(WMTurnierEngine.phaseAnzeigeName(spiel.phase))
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }

                Button {
                    ausgewaehltesSpiel = spiel
                } label: {
                    Text("Ergebnis eintragen")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.orange)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Gruppenphase

    private var gruppenphaseSection: some View {
        Group {
            // Aktuelle Spieltag-Spiele
            Section(manager.phaseAnzeigeName) {
                let spiele = manager.aktuellerSpieltagSpiele
                if spiele.isEmpty {
                    Text("Keine Spiele für diesen Spieltag")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(spiele, id: \.id) { spiel in
                        SpielZeile(spiel: spiel, manager: manager)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if !spiel.istAbgeschlossen && spielerIstBeteiligt(spiel: spiel) {
                                    ausgewaehltesSpiel = spiel
                                }
                            }
                    }
                }
            }

            // Gruppentabellen
            ForEach(Array(manager.gruppen.enumerated()), id: \.offset) { index, gruppe in
                Section("Gruppe \(WMTurnierEngine.gruppenBuchstabe(index))") {
                    ForEach(Array(gruppe.enumerated()), id: \.element.id) { pos, team in
                        GruppenTabellenZeile(position: pos + 1, team: team, kommtWeiter: pos < 2)
                    }
                }
            }

            // Vorherige Spieltage
            if manager.aktuellerSpieltag > 1 {
                Section("Vorherige Spieltage") {
                    ForEach(1..<manager.aktuellerSpieltag, id: \.self) { spieltag in
                        DisclosureGroup("Spieltag \(spieltag)") {
                            ForEach(manager.gruppenSpiele.filter { $0.runde == spieltag }, id: \.id) { spiel in
                                SpielZeile(spiel: spiel, manager: manager)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - KO-Phase

    private var koPhaseSection: some View {
        Group {
            // Aktuelle KO-Phase
            if manager.phase == .finale {
                // Finale und Platz 3 gleichzeitig
                if let finale = manager.finaleSpiel {
                    Section("🏆 Finale") {
                        SpielZeile(spiel: finale, manager: manager)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if !finale.istAbgeschlossen && spielerIstBeteiligt(spiel: finale) {
                                    ausgewaehltesSpiel = finale
                                }
                            }
                    }
                }

                if let platz3 = manager.platz3Spiel {
                    Section("🥉 Spiel um Platz 3") {
                        SpielZeile(spiel: platz3, manager: manager)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if !platz3.istAbgeschlossen && spielerIstBeteiligt(spiel: platz3) {
                                    ausgewaehltesSpiel = platz3
                                }
                            }
                    }
                }
            } else {
                Section(WMTurnierEngine.phaseAnzeigeName(manager.phase.rawValue)) {
                    ForEach(manager.aktuelleKOSpiele, id: \.id) { spiel in
                        SpielZeile(spiel: spiel, manager: manager)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if !spiel.istAbgeschlossen && spielerIstBeteiligt(spiel: spiel) {
                                    ausgewaehltesSpiel = spiel
                                }
                            }
                    }
                }
            }

            // KO-Bracket Übersicht
            koVerlaufSection
        }
    }

    private var koVerlaufSection: some View {
        let koSpiele = manager.alleSpiele.filter { $0.phase != "gruppenphase" }
        let phasen = ["achtelfinale", "viertelfinale", "halbfinale", "platz3", "finale"]
        let vorhandene = phasen.filter { phase in koSpiele.contains { $0.phase == phase } }

        return Group {
            if vorhandene.count > 1 {
                Section("Turnierbaum") {
                    ForEach(vorhandene, id: \.self) { phase in
                        let phasenSpiele = koSpiele.filter { $0.phase == phase }
                        DisclosureGroup(WMTurnierEngine.phaseAnzeigeName(phase)) {
                            ForEach(phasenSpiele, id: \.id) { spiel in
                                SpielZeile(spiel: spiel, manager: manager)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Endergebnis

    private var endergebnisSection: some View {
        Group {
            // Podium
            Section {
                VStack(spacing: 16) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(.yellow)

                    Text("Turnier beendet!")
                        .font(.title2.bold())

                    if let finale = manager.finaleSpiel,
                       let gewinner = manager.teamDaten(fuerID: finale.gewinnerID) {
                        VStack(spacing: 4) {
                            Text("🥇 1. Platz")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(gewinner.anzeigeName)
                                .font(.title3.bold())
                                .foregroundStyle(.orange)
                        }
                    }

                    HStack(spacing: 30) {
                        if let finale = manager.finaleSpiel,
                           let zweiter = manager.teamDaten(fuerID: finale.verliererID) {
                            VStack(spacing: 4) {
                                Text("🥈 2. Platz")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(zweiter.anzeigeName)
                                    .font(.subheadline.bold())
                            }
                        }

                        if let platz3 = manager.platz3Spiel,
                           let dritter = manager.teamDaten(fuerID: platz3.gewinnerID) {
                            VStack(spacing: 4) {
                                Text("🥉 3. Platz")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(dritter.anzeigeName)
                                    .font(.subheadline.bold())
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }

            // Gruppenergebnisse
            ForEach(Array(manager.gruppen.enumerated()), id: \.offset) { index, gruppe in
                Section("Gruppe \(WMTurnierEngine.gruppenBuchstabe(index))") {
                    ForEach(Array(gruppe.enumerated()), id: \.element.id) { pos, team in
                        GruppenTabellenZeile(position: pos + 1, team: team, kommtWeiter: false)
                    }
                }
            }

            // Alle KO-Ergebnisse
            koVerlaufSection

            if manager.istGastgeber {
                Section {
                    Button {
                        manager.zuruecksetzen()
                    } label: {
                        Label("Neues Turnier", systemImage: "arrow.counterclockwise")
                            .frame(maxWidth: .infinity)
                            .font(.headline)
                    }
                }
            }
        }
    }

    private func spielerIstBeteiligt(spiel: SpielDaten) -> Bool {
        guard let eigenesTeam = manager.eigenerGeraeteIDInTeam else { return false }
        return spiel.team1ID == eigenesTeam.id || spiel.team2ID == eigenesTeam.id
    }
}

// MARK: - SpielZeile

struct SpielZeile: View {
    let spiel: SpielDaten
    let manager: TournamentManager

    var body: some View {
        let team1 = manager.teamDaten(fuerID: spiel.team1ID)
        let team2 = manager.teamDaten(fuerID: spiel.team2ID)

        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Image(systemName: "tablecells")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("Tisch \(spiel.tischNummer)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text(team1?.anzeigeName ?? "???")
                        .fontWeight(spiel.gewinnerID == spiel.team1ID ? .bold : .regular)
                        .foregroundStyle(spiel.gewinnerID == spiel.team1ID ? .orange : .primary)

                    Text("vs")
                        .foregroundStyle(.secondary)

                    Text(team2?.anzeigeName ?? "???")
                        .fontWeight(spiel.gewinnerID == spiel.team2ID ? .bold : .regular)
                        .foregroundStyle(spiel.gewinnerID == spiel.team2ID ? .orange : .primary)
                }
                .font(.subheadline)
            }

            Spacer()

            if spiel.istAbgeschlossen {
                VStack(alignment: .trailing) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("+\(spiel.becherDifferenz)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Offen")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - GruppenTabellenZeile

struct GruppenTabellenZeile: View {
    let position: Int
    let team: TeamDaten
    var kommtWeiter: Bool = false

    var body: some View {
        HStack {
            Text("\(position).")
                .font(.headline)
                .foregroundStyle(kommtWeiter ? .orange : .secondary)
                .frame(width: 28)

            if position == 1 {
                Image(systemName: "star.fill")
                    .foregroundStyle(.yellow)
                    .font(.caption)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(team.anzeigeName)
                    .font(.subheadline.bold())
                HStack(spacing: 8) {
                    Text("\(team.siege)S \(team.niederlagen)N")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("Becher: \(team.becherDifferenz > 0 ? "+" : "")\(team.becherDifferenz)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(team.punkte)")
                    .font(.headline)
                    .foregroundStyle(.orange)
                Text("Pkt")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if kommtWeiter {
                Image(systemName: "arrow.right.circle.fill")
                    .foregroundStyle(.green)
                    .font(.caption)
            }
        }
    }
}
