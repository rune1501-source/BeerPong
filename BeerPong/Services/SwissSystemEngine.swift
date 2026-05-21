import Foundation

struct SpielPaarung {
    let team1ID: String
    let team2ID: String
    let runde: Int
    let tischNummer: Int
    let phase: String
}

struct WMTurnierEngine {

    // MARK: - Gruppen einteilen

    /// Teilt Teams in Gruppen à ~4 auf
    static func gruppenEinteilen(teamIDs: [String]) -> [[String]] {
        let anzahl = teamIDs.count
        guard anzahl >= 2 else { return [teamIDs] }

        let anzahlGruppen: Int
        if anzahl <= 4 {
            anzahlGruppen = 1
        } else {
            anzahlGruppen = anzahl / 4
        }

        var gruppen: [[String]] = Array(repeating: [], count: max(1, anzahlGruppen))

        for (index, teamID) in teamIDs.enumerated() {
            gruppen[index % gruppen.count].append(teamID)
        }

        return gruppen
    }

    static func gruppenBuchstabe(_ index: Int) -> String {
        let buchstaben = ["A", "B", "C", "D", "E", "F", "G", "H"]
        return index < buchstaben.count ? buchstaben[index] : "\(index + 1)"
    }

    // MARK: - Gruppenphase Spiele

    /// Generiert alle Round-Robin-Spiele für alle Gruppen
    static func alleGruppenSpieleGenerieren(gruppen: [[String]], tischAnzahl: Int) -> [SpielPaarung] {
        var allePaarungen: [SpielPaarung] = []

        for gruppeTeamIDs in gruppen {
            let paarungen = roundRobinPaarungen(teamIDs: gruppeTeamIDs, tischAnzahl: tischAnzahl)
            allePaarungen.append(contentsOf: paarungen)
        }

        return allePaarungen
    }

    /// Round-Robin für eine einzelne Gruppe
    private static func roundRobinPaarungen(teamIDs: [String], tischAnzahl: Int) -> [SpielPaarung] {
        var paarungen: [SpielPaarung] = []
        let n = teamIDs.count

        if n == 4 {
            // 3 Spieltage, optimal verteilt
            let spieltage: [[(Int, Int)]] = [
                [(0, 1), (2, 3)],
                [(0, 2), (1, 3)],
                [(0, 3), (1, 2)]
            ]

            var tischCounter = 0
            for (spieltag, paare) in spieltage.enumerated() {
                for (i, j) in paare {
                    paarungen.append(SpielPaarung(
                        team1ID: teamIDs[i],
                        team2ID: teamIDs[j],
                        runde: spieltag + 1,
                        tischNummer: (tischCounter % tischAnzahl) + 1,
                        phase: "gruppenphase"
                    ))
                    tischCounter += 1
                }
            }
        } else if n == 3 {
            let paare: [(Int, Int)] = [(0, 1), (0, 2), (1, 2)]
            for (spieltag, (i, j)) in paare.enumerated() {
                paarungen.append(SpielPaarung(
                    team1ID: teamIDs[i],
                    team2ID: teamIDs[j],
                    runde: spieltag + 1,
                    tischNummer: (spieltag % tischAnzahl) + 1,
                    phase: "gruppenphase"
                ))
            }
        } else if n == 5 {
            // 5 Teams: 10 Spiele über 5 Spieltage
            let spieltage: [[(Int, Int)]] = [
                [(0, 1), (2, 3)],
                [(0, 2), (3, 4)],
                [(1, 3), (0, 4)],
                [(1, 4), (2, 0)],
                [(2, 4), (3, 1)]
            ]
            // Deduplizieren (manche Paare doppelt wegen der 5er-Verteilung)
            var gesehen: Set<String> = []
            var tischCounter = 0
            for (spieltag, paare) in spieltage.enumerated() {
                for (i, j) in paare {
                    let key = "\(min(i,j))-\(max(i,j))"
                    guard !gesehen.contains(key), i < n, j < n else { continue }
                    gesehen.insert(key)
                    paarungen.append(SpielPaarung(
                        team1ID: teamIDs[i],
                        team2ID: teamIDs[j],
                        runde: spieltag + 1,
                        tischNummer: (tischCounter % tischAnzahl) + 1,
                        phase: "gruppenphase"
                    ))
                    tischCounter += 1
                }
            }
            // Restliche Paarungen die fehlen
            for i in 0..<n {
                for j in (i+1)..<n {
                    let key = "\(i)-\(j)"
                    if !gesehen.contains(key) {
                        gesehen.insert(key)
                        paarungen.append(SpielPaarung(
                            team1ID: teamIDs[i],
                            team2ID: teamIDs[j],
                            runde: paarungen.count / 2 + 1,
                            tischNummer: (tischCounter % tischAnzahl) + 1,
                            phase: "gruppenphase"
                        ))
                        tischCounter += 1
                    }
                }
            }
        } else {
            // Generische Round-Robin
            var tischCounter = 0
            var spieltag = 1
            var spieleImSpieltag = 0
            let spieleProSpieltag = max(1, n / 2)

            for i in 0..<n {
                for j in (i+1)..<n {
                    paarungen.append(SpielPaarung(
                        team1ID: teamIDs[i],
                        team2ID: teamIDs[j],
                        runde: spieltag,
                        tischNummer: (tischCounter % tischAnzahl) + 1,
                        phase: "gruppenphase"
                    ))
                    tischCounter += 1
                    spieleImSpieltag += 1
                    if spieleImSpieltag >= spieleProSpieltag {
                        spieleImSpieltag = 0
                        spieltag += 1
                    }
                }
            }
        }

        return paarungen
    }

    // MARK: - KO-Runde

    /// Bestimmt die erste KO-Phase basierend auf Teamanzahl
    static func ersteKOPhase(anzahlWeiterkommende: Int) -> String {
        if anzahlWeiterkommende >= 16 { return "achtelfinale" }
        if anzahlWeiterkommende >= 8 { return "viertelfinale" }
        if anzahlWeiterkommende >= 4 { return "halbfinale" }
        return "finale"
    }

    /// Nächste KO-Phase nach der aktuellen
    static func naechstePhase(nach phase: String) -> String? {
        switch phase {
        case "achtelfinale": return "viertelfinale"
        case "viertelfinale": return "halbfinale"
        case "halbfinale": return "finale"
        default: return nil
        }
    }

    /// Phase-Anzeigename
    static func phaseAnzeigeName(_ phase: String) -> String {
        switch phase {
        case "gruppenphase": return "Gruppenphase"
        case "achtelfinale": return "Achtelfinale"
        case "viertelfinale": return "Viertelfinale"
        case "halbfinale": return "Halbfinale"
        case "platz3": return "Spiel um Platz 3"
        case "finale": return "Finale"
        default: return phase.capitalized
        }
    }

    /// Generiert KO-Spiele mit Cross-Seeding
    static func koSpieleGenerieren(teamIDs: [String], phase: String, tischAnzahl: Int) -> [SpielPaarung] {
        var paarungen: [SpielPaarung] = []
        let anzahl = teamIDs.count

        for i in 0..<(anzahl / 2) {
            paarungen.append(SpielPaarung(
                team1ID: teamIDs[i],
                team2ID: teamIDs[anzahl - 1 - i],
                runde: 0,
                tischNummer: (i % tischAnzahl) + 1,
                phase: phase
            ))
        }

        return paarungen
    }

    // MARK: - Gruppenauswertung

    /// Sortiert Teams einer Gruppe nach Punkten und Becherdifferenz
    static func gruppenTabelle(teams: [TeamDaten]) -> [TeamDaten] {
        teams.sorted { a, b in
            if a.punkte != b.punkte { return a.punkte > b.punkte }
            if a.becherDifferenz != b.becherDifferenz { return a.becherDifferenz > b.becherDifferenz }
            return a.siege > b.siege
        }
    }

    /// Ermittelt weiterkommende Teams aus Gruppen (Top 2 pro Gruppe)
    static func weiterkommendeTeams(gruppen: [[TeamDaten]]) -> [String] {
        var gruppenSieger: [TeamDaten] = []
        var gruppenZweite: [TeamDaten] = []

        for gruppe in gruppen {
            let sortiert = gruppenTabelle(teams: gruppe)
            if let erster = sortiert.first {
                gruppenSieger.append(erster)
            }
            if sortiert.count >= 2 {
                gruppenZweite.append(sortiert[1])
            }
        }

        // Sortiere Sieger und Zweite jeweils nach Stärke
        gruppenSieger.sort { a, b in
            if a.punkte != b.punkte { return a.punkte > b.punkte }
            return a.becherDifferenz > b.becherDifferenz
        }
        gruppenZweite.sort { a, b in
            if a.punkte != b.punkte { return a.punkte > b.punkte }
            return a.becherDifferenz > b.becherDifferenz
        }

        // Cross-Seeding: Gruppensieger zuerst, dann Zweite
        return (gruppenSieger + gruppenZweite).map(\.id)
    }

    /// Maximale Anzahl Spieltage in der Gruppenphase
    static func anzahlSpieltage(gruppenGroesse: Int) -> Int {
        switch gruppenGroesse {
        case 2: return 1
        case 3: return 3
        case 4: return 3
        case 5: return 5
        default: return max(1, gruppenGroesse - 1)
        }
    }
}
