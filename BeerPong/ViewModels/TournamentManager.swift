import Foundation
import SwiftUI
import CloudKit

enum TurnierPhase: String {
    case lobby
    case auslosung
    case gruppenphase
    case achtelfinale
    case viertelfinale
    case halbfinale
    case finale      // umfasst auch Spiel um Platz 3
    case beendet
}

@Observable
final class TournamentManager {
    var turnierRecord: CKRecord?
    var spielerRecords: [CKRecord] = []
    var teamRecords: [CKRecord] = []
    var spielRecords: [CKRecord] = []

    var lobbyCode: String = ""
    var turnierName: String = "BeerPong Turnier"
    var eigenerName: String = ""
    var tischAnzahl: Int = 1
    var becherProSeite: Int = 10
    var phase: TurnierPhase = .lobby
    var aktuellerSpieltag: Int = 1

    var istGastgeber: Bool = false
    var istBeigetreten: Bool = false
    var ladeVorgang: Bool = false
    var fehlerNachricht: String?

    var pollingTimer: Timer?

    private let cloud = CloudKitService.shared
    private var geraeteID: String { cloud.geraeteID() }

    // MARK: - Berechnete Eigenschaften

    var spielerNamen: [String] {
        spielerRecords.compactMap { $0["name"] as? String }
    }

    var teams: [TeamDaten] {
        teamRecords.map { TeamDaten(record: $0) }
    }

    /// Teams sortiert nach Punkten (für Gesamtansicht)
    var teamsSortiert: [TeamDaten] {
        teams.sorted { a, b in
            if a.punkte != b.punkte { return a.punkte > b.punkte }
            if a.becherDifferenz != b.becherDifferenz { return a.becherDifferenz > b.becherDifferenz }
            return a.siege > b.siege
        }
    }

    /// Teams gruppiert nach Gruppe
    var gruppen: [[TeamDaten]] {
        let maxGruppe = teams.map(\.gruppe).max() ?? 0
        var result: [[TeamDaten]] = []
        for g in 0...maxGruppe {
            let gruppeTeams = teams.filter { $0.gruppe == g }
            if !gruppeTeams.isEmpty {
                result.append(WMTurnierEngine.gruppenTabelle(teams: gruppeTeams))
            }
        }
        return result
    }

    var anzahlGruppen: Int { gruppen.count }

    var alleSpiele: [SpielDaten] {
        spielRecords.map { SpielDaten(record: $0) }
    }

    /// Alle Gruppenphase-Spiele
    var gruppenSpiele: [SpielDaten] {
        alleSpiele.filter { $0.phase == "gruppenphase" }
    }

    /// Spiele des aktuellen Spieltags (Gruppenphase)
    var aktuellerSpieltagSpiele: [SpielDaten] {
        gruppenSpiele.filter { $0.runde == aktuellerSpieltag }
    }

    /// Maximale Spieltag-Nummer
    var maxSpieltag: Int {
        gruppenSpiele.map(\.runde).max() ?? 3
    }

    /// Spiele der aktuellen KO-Phase
    var aktuelleKOSpiele: [SpielDaten] {
        alleSpiele.filter { $0.phase == phase.rawValue }
    }

    /// Finale-Spiel
    var finaleSpiel: SpielDaten? {
        alleSpiele.first { $0.phase == "finale" }
    }

    /// Platz 3 Spiel
    var platz3Spiel: SpielDaten? {
        alleSpiele.first { $0.phase == "platz3" }
    }

    var hatGenugSpieler: Bool {
        spielerRecords.count >= 4 && spielerRecords.count.isMultiple(of: 2)
    }

    var eigenerGeraeteIDInTeam: TeamDaten? {
        teams.first { $0.spieler1GeraeteID == geraeteID || $0.spieler2GeraeteID == geraeteID }
    }

    /// Eigenes aktuelles Spiel (Gruppenphase oder KO)
    var eigenesAktuellesSpiel: SpielDaten? {
        guard let team = eigenerGeraeteIDInTeam else { return nil }
        let relevante: [SpielDaten]
        if phase == .gruppenphase {
            relevante = aktuellerSpieltagSpiele
        } else if phase == .finale {
            // Sowohl Finale als auch Platz 3
            relevante = alleSpiele.filter { $0.phase == "finale" || $0.phase == "platz3" }
        } else {
            relevante = aktuelleKOSpiele
        }
        return relevante.first {
            !$0.istAbgeschlossen && ($0.team1ID == team.id || $0.team2ID == team.id)
        }
    }

    /// Prüft ob alle Spiele der aktuellen Phase abgeschlossen sind
    var alleAktuellenSpieleAbgeschlossen: Bool {
        let spiele: [SpielDaten]
        if phase == .gruppenphase {
            spiele = aktuellerSpieltagSpiele
        } else if phase == .finale {
            spiele = alleSpiele.filter { $0.phase == "finale" || $0.phase == "platz3" }
        } else {
            spiele = aktuelleKOSpiele
        }
        return !spiele.isEmpty && spiele.allSatisfy(\.istAbgeschlossen)
    }

    /// Ob die gesamte Gruppenphase abgeschlossen ist
    var gruppenphaseAbgeschlossen: Bool {
        let alle = gruppenSpiele
        return !alle.isEmpty && alle.allSatisfy(\.istAbgeschlossen)
    }

    /// Aktueller Phasen-Name als String
    var phaseAnzeigeName: String {
        if phase == .gruppenphase {
            return "Gruppenphase – Spieltag \(aktuellerSpieltag)"
        }
        return WMTurnierEngine.phaseAnzeigeName(phase.rawValue)
    }

    /// Ob das Turnier in einer KO-Phase ist
    var istKOPhase: Bool {
        switch phase {
        case .achtelfinale, .viertelfinale, .halbfinale, .finale:
            return true
        default:
            return false
        }
    }

    func teamDaten(fuerID id: String) -> TeamDaten? {
        teams.first { $0.id == id }
    }

    func teamRecord(fuerID id: String) -> CKRecord? {
        teamRecords.first { $0.recordID.recordName == id }
    }

    func spielRecord(fuerID id: String) -> CKRecord? {
        spielRecords.first { $0.recordID.recordName == id }
    }

    // MARK: - Turnier erstellen

    func turnierErstellen() async {
        ladeVorgang = true
        fehlerNachricht = nil

        let record = CKRecord(recordType: "BPTurnier")
        let code = LobbyState.generateCode()
        record["lobbyCode"] = code as CKRecordValue
        record["name"] = turnierName as CKRecordValue
        record["gastgeberName"] = eigenerName as CKRecordValue
        record["tischAnzahl"] = tischAnzahl as CKRecordValue
        record["becherProSeite"] = becherProSeite as CKRecordValue
        record["aktuelleRunde"] = 1 as CKRecordValue
        record["status"] = TurnierPhase.lobby.rawValue as CKRecordValue

        do {
            try await cloud.erstelleTurnier(record)
            turnierRecord = record
            lobbyCode = code
            istGastgeber = true
            phase = .lobby

            let ref = CKRecord.Reference(recordID: record.recordID, action: .none)
            let spielerRecord = try await cloud.spielerBeitreten(turnierRef: ref, name: eigenerName, geraeteID: geraeteID)
            spielerRecords = [spielerRecord]
            istBeigetreten = true

            try await cloud.abonniereAenderungen(turnierRecordID: record.recordID, subscriptionID: code)
            startePolling()
        } catch {
            fehlerNachricht = "Fehler beim Erstellen: \(error.localizedDescription)"
        }

        ladeVorgang = false
    }

    // MARK: - Turnier beitreten

    func turnierBeitreten(code: String) async {
        ladeVorgang = true
        fehlerNachricht = nil

        do {
            guard let record = try await cloud.ladeTurnier(lobbyCode: code) else {
                fehlerNachricht = "Kein Turnier mit diesem Code gefunden"
                ladeVorgang = false
                return
            }

            turnierRecord = record
            lobbyCode = code
            turnierName = record["name"] as? String ?? ""
            tischAnzahl = record["tischAnzahl"] as? Int ?? 1
            becherProSeite = record["becherProSeite"] as? Int ?? 10
            aktuellerSpieltag = record["aktuelleRunde"] as? Int ?? 1
            phase = TurnierPhase(rawValue: record["status"] as? String ?? "lobby") ?? .lobby

            let ref = CKRecord.Reference(recordID: record.recordID, action: .none)
            let vorhandeneSpieler = try await cloud.ladeSpieler(turnierRef: ref)
            let bereitsVorhanden = vorhandeneSpieler.contains { $0["geraeteID"] as? String == geraeteID }

            if !bereitsVorhanden && phase == .lobby {
                let spielerRecord = try await cloud.spielerBeitreten(turnierRef: ref, name: eigenerName, geraeteID: geraeteID)
                spielerRecords = vorhandeneSpieler + [spielerRecord]
            } else {
                spielerRecords = vorhandeneSpieler
            }

            istBeigetreten = true
            teamRecords = try await cloud.ladeTeams(turnierRef: ref)
            spielRecords = try await cloud.ladeSpiele(turnierRef: ref)

            try await cloud.abonniereAenderungen(turnierRecordID: record.recordID, subscriptionID: code)
            startePolling()
        } catch {
            fehlerNachricht = "Fehler beim Beitreten: \(error.localizedDescription)"
        }

        ladeVorgang = false
    }

    // MARK: - Daten aktualisieren

    func datenAktualisieren() async {
        guard let turnierRecord else { return }

        let ref = CKRecord.Reference(recordID: turnierRecord.recordID, action: .none)

        do {
            if let aktualisiert = try await cloud.ladeTurnier(lobbyCode: lobbyCode) {
                self.turnierRecord = aktualisiert
                phase = TurnierPhase(rawValue: aktualisiert["status"] as? String ?? "lobby") ?? .lobby
                aktuellerSpieltag = aktualisiert["aktuelleRunde"] as? Int ?? 1
                tischAnzahl = aktualisiert["tischAnzahl"] as? Int ?? 1
                becherProSeite = aktualisiert["becherProSeite"] as? Int ?? 10
            }

            spielerRecords = try await cloud.ladeSpieler(turnierRef: ref)
            teamRecords = try await cloud.ladeTeams(turnierRef: ref)
            spielRecords = try await cloud.ladeSpiele(turnierRef: ref)
        } catch {
            // Stille Fehlerbehandlung beim Polling
        }
    }

    // MARK: - Polling

    func startePolling() {
        stoppePolling()
        pollingTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                await self.datenAktualisieren()
            }
        }
    }

    func stoppePolling() {
        pollingTimer?.invalidate()
        pollingTimer = nil
    }

    // MARK: - Teams auslosen (nur Gastgeber)

    func teamsAuslosen() async -> [(String, String)] {
        guard istGastgeber else { return [] }

        var namen = spielerNamen.shuffled()
        var gezogeneTeams: [(String, String)] = []
        var teamCKRecords: [CKRecord] = []

        guard let turnierRecord else { return [] }
        let ref = CKRecord.Reference(recordID: turnierRecord.recordID, action: .none)

        while namen.count >= 2 {
            let s1 = namen.removeFirst()
            let s2 = namen.removeFirst()
            gezogeneTeams.append((s1, s2))

            let geraeteID1 = spielerRecords.first { $0["name"] as? String == s1 }?["geraeteID"] as? String ?? ""
            let geraeteID2 = spielerRecords.first { $0["name"] as? String == s2 }?["geraeteID"] as? String ?? ""

            let teamRecord = CKRecord(recordType: "BPTeam")
            teamRecord["turnierRef"] = ref
            teamRecord["spieler1Name"] = s1 as CKRecordValue
            teamRecord["spieler2Name"] = s2 as CKRecordValue
            teamRecord["spieler1GeraeteID"] = geraeteID1 as CKRecordValue
            teamRecord["spieler2GeraeteID"] = geraeteID2 as CKRecordValue
            teamRecord["siege"] = 0 as CKRecordValue
            teamRecord["niederlagen"] = 0 as CKRecordValue
            teamRecord["becherDifferenz"] = 0 as CKRecordValue
            teamRecord["punkte"] = 0 as CKRecordValue
            teamRecord["gegnerIDs"] = "" as CKRecordValue
            teamRecord["gruppe"] = 0 as CKRecordValue
            teamCKRecords.append(teamRecord)
        }

        do {
            try await cloud.speichereTeams(teamCKRecords)
            teamRecords = teamCKRecords

            turnierRecord["status"] = TurnierPhase.auslosung.rawValue as CKRecordValue
            self.turnierRecord = try await cloud.aktualisiereTurnier(turnierRecord)
            phase = .auslosung
        } catch {
            fehlerNachricht = "Fehler beim Auslosen: \(error.localizedDescription)"
        }

        return gezogeneTeams
    }

    // MARK: - Turnier starten (nur Gastgeber)

    func turnierStarten() async {
        guard istGastgeber, let turnierRecord else { return }

        // 1. Gruppen einteilen
        let teamIDs = teamRecords.map { $0.recordID.recordName }
        let gruppenZuteilung = WMTurnierEngine.gruppenEinteilen(teamIDs: teamIDs)

        // 2. Gruppenzuweisung in TeamRecords speichern
        for (gruppenIndex, gruppeIDs) in gruppenZuteilung.enumerated() {
            for teamID in gruppeIDs {
                if let record = teamRecord(fuerID: teamID) {
                    record["gruppe"] = gruppenIndex as CKRecordValue
                    do {
                        let aktualisiert = try await cloud.aktualisiereTeam(record)
                        if let idx = teamRecords.firstIndex(where: { $0.recordID == aktualisiert.recordID }) {
                            teamRecords[idx] = aktualisiert
                        }
                    } catch {
                        fehlerNachricht = "Fehler bei Gruppenzuweisung: \(error.localizedDescription)"
                        return
                    }
                }
            }
        }

        // 3. Alle Gruppenphase-Spiele generieren
        let paarungen = WMTurnierEngine.alleGruppenSpieleGenerieren(
            gruppen: gruppenZuteilung,
            tischAnzahl: tischAnzahl
        )

        let ref = CKRecord.Reference(recordID: turnierRecord.recordID, action: .none)
        var spielCKRecords: [CKRecord] = []

        for paarung in paarungen {
            let spielRecord = CKRecord(recordType: "BPSpiel")
            spielRecord["turnierRef"] = ref
            spielRecord["team1ID"] = paarung.team1ID as CKRecordValue
            spielRecord["team2ID"] = paarung.team2ID as CKRecordValue
            spielRecord["gewinnerID"] = "" as CKRecordValue
            spielRecord["becherDifferenz"] = 0 as CKRecordValue
            spielRecord["runde"] = paarung.runde as CKRecordValue
            spielRecord["tischNummer"] = paarung.tischNummer as CKRecordValue
            spielRecord["istAbgeschlossen"] = 0 as CKRecordValue
            spielRecord["phase"] = paarung.phase as CKRecordValue
            spielCKRecords.append(spielRecord)
        }

        do {
            try await cloud.speichereSpiele(spielCKRecords)
            spielRecords = spielCKRecords

            // 4. Status aktualisieren
            aktuellerSpieltag = 1
            turnierRecord["aktuelleRunde"] = 1 as CKRecordValue
            turnierRecord["status"] = TurnierPhase.gruppenphase.rawValue as CKRecordValue
            self.turnierRecord = try await cloud.aktualisiereTurnier(turnierRecord)
            phase = .gruppenphase

            // Benachrichtigungen für Spieltag 1
            benachrichtigungenSenden(fuerSpiele: aktuellerSpieltagSpiele)
        } catch {
            fehlerNachricht = "Fehler beim Starten: \(error.localizedDescription)"
        }
    }

    // MARK: - Ergebnis eintragen

    func ergebnisEintragen(spielID: String, gewinnerTeamID: String, becherDifferenz: Int) async {
        guard let spielCK = spielRecord(fuerID: spielID) else { return }

        let t1 = spielCK["team1ID"] as? String ?? ""
        let t2 = spielCK["team2ID"] as? String ?? ""
        let verliererTeamID = gewinnerTeamID == t1 ? t2 : t1

        spielCK["gewinnerID"] = gewinnerTeamID as CKRecordValue
        spielCK["becherDifferenz"] = becherDifferenz as CKRecordValue
        spielCK["istAbgeschlossen"] = 1 as CKRecordValue

        do {
            let aktualisiert = try await cloud.aktualisiereSpiel(spielCK)
            if let idx = spielRecords.firstIndex(where: { $0.recordID == aktualisiert.recordID }) {
                spielRecords[idx] = aktualisiert
            }

            // Gewinner-Team aktualisieren
            if let gewinnerCK = teamRecord(fuerID: gewinnerTeamID) {
                let siege = (gewinnerCK["siege"] as? Int ?? 0) + 1
                let diff = (gewinnerCK["becherDifferenz"] as? Int ?? 0) + becherDifferenz
                let gegner = (gewinnerCK["gegnerIDs"] as? String ?? "")
                gewinnerCK["siege"] = siege as CKRecordValue
                gewinnerCK["becherDifferenz"] = diff as CKRecordValue
                gewinnerCK["punkte"] = (siege * 3) as CKRecordValue  // WM-Format: 3 Punkte pro Sieg
                gewinnerCK["gegnerIDs"] = (gegner.isEmpty ? verliererTeamID : "\(gegner),\(verliererTeamID)") as CKRecordValue
                let akt = try await cloud.aktualisiereTeam(gewinnerCK)
                if let idx = teamRecords.firstIndex(where: { $0.recordID == akt.recordID }) {
                    teamRecords[idx] = akt
                }
            }

            // Verlierer-Team aktualisieren
            if let verliererCK = teamRecord(fuerID: verliererTeamID) {
                let niederlagen = (verliererCK["niederlagen"] as? Int ?? 0) + 1
                let diff = (verliererCK["becherDifferenz"] as? Int ?? 0) - becherDifferenz
                let gegner = (verliererCK["gegnerIDs"] as? String ?? "")
                verliererCK["niederlagen"] = niederlagen as CKRecordValue
                verliererCK["becherDifferenz"] = diff as CKRecordValue
                verliererCK["gegnerIDs"] = (gegner.isEmpty ? gewinnerTeamID : "\(gegner),\(gewinnerTeamID)") as CKRecordValue
                let akt = try await cloud.aktualisiereTeam(verliererCK)
                if let idx = teamRecords.firstIndex(where: { $0.recordID == akt.recordID }) {
                    teamRecords[idx] = akt
                }
            }

            // Profil aktualisieren
            aktualisiereProfilNachSpiel(istSieg: gewinnerTeamID == eigenerGeraeteIDInTeam?.id, becherDiff: becherDifferenz)

            await datenAktualisieren()

            // Phase-Fortschritt prüfen (nur Gastgeber)
            if istGastgeber {
                await pruefePhasenFortschritt()
            }
        } catch {
            fehlerNachricht = "Fehler beim Eintragen: \(error.localizedDescription)"
        }
    }

    // MARK: - Phasen-Fortschritt

    private func pruefePhasenFortschritt() async {
        switch phase {
        case .gruppenphase:
            await pruefeGruppenphase()
        case .achtelfinale, .viertelfinale, .halbfinale:
            await pruefeKOPhase()
        case .finale:
            await pruefeFinale()
        default:
            break
        }
    }

    private func pruefeGruppenphase() async {
        // Prüfe ob alle Spiele des aktuellen Spieltags abgeschlossen sind
        let spieltagSpiele = gruppenSpiele.filter { $0.runde == aktuellerSpieltag }
        let spieltagFertig = !spieltagSpiele.isEmpty && spieltagSpiele.allSatisfy(\.istAbgeschlossen)

        guard spieltagFertig else { return }

        if gruppenphaseAbgeschlossen {
            // Gruppenphase beendet → KO-Runde starten
            await koRundeStarten()
        } else {
            // Nächster Spieltag
            aktuellerSpieltag += 1
            if let turnierRecord {
                turnierRecord["aktuelleRunde"] = aktuellerSpieltag as CKRecordValue
                do {
                    self.turnierRecord = try await cloud.aktualisiereTurnier(turnierRecord)
                } catch {}
            }
            benachrichtigungenSenden(fuerSpiele: aktuellerSpieltagSpiele)
        }
    }

    private func koRundeStarten() async {
        guard let turnierRecord else { return }
        let ref = CKRecord.Reference(recordID: turnierRecord.recordID, action: .none)

        // Weiterkommende Teams ermitteln
        let weiterkommendeIDs = WMTurnierEngine.weiterkommendeTeams(gruppen: gruppen)
        let erstePhase = WMTurnierEngine.ersteKOPhase(anzahlWeiterkommende: weiterkommendeIDs.count)

        // KO-Spiele generieren
        let paarungen = WMTurnierEngine.koSpieleGenerieren(
            teamIDs: weiterkommendeIDs,
            phase: erstePhase,
            tischAnzahl: tischAnzahl
        )

        var spielCKRecords: [CKRecord] = []
        for paarung in paarungen {
            let spielRecord = CKRecord(recordType: "BPSpiel")
            spielRecord["turnierRef"] = ref
            spielRecord["team1ID"] = paarung.team1ID as CKRecordValue
            spielRecord["team2ID"] = paarung.team2ID as CKRecordValue
            spielRecord["gewinnerID"] = "" as CKRecordValue
            spielRecord["becherDifferenz"] = 0 as CKRecordValue
            spielRecord["runde"] = 0 as CKRecordValue
            spielRecord["tischNummer"] = paarung.tischNummer as CKRecordValue
            spielRecord["istAbgeschlossen"] = 0 as CKRecordValue
            spielRecord["phase"] = paarung.phase as CKRecordValue
            spielCKRecords.append(spielRecord)
        }

        do {
            try await cloud.speichereSpiele(spielCKRecords)
            spielRecords.append(contentsOf: spielCKRecords)

            let neuePhase = TurnierPhase(rawValue: erstePhase) ?? .halbfinale
            phase = neuePhase
            turnierRecord["status"] = neuePhase.rawValue as CKRecordValue
            self.turnierRecord = try await cloud.aktualisiereTurnier(turnierRecord)

            benachrichtigungenSenden(fuerSpiele: aktuelleKOSpiele)
        } catch {
            fehlerNachricht = "Fehler beim Starten der KO-Runde: \(error.localizedDescription)"
        }
    }

    private func pruefeKOPhase() async {
        let aktuelleSpiele = aktuelleKOSpiele
        let alleFertig = !aktuelleSpiele.isEmpty && aktuelleSpiele.allSatisfy(\.istAbgeschlossen)

        guard alleFertig else { return }

        if phase == .halbfinale {
            // Nach Halbfinale: Finale + Platz 3 generieren
            await finaleUndPlatz3Generieren()
        } else if let naechste = WMTurnierEngine.naechstePhase(nach: phase.rawValue) {
            // Nächste KO-Phase
            await naechsteKOPhaseGenerieren(phase: naechste)
        }
    }

    private func naechsteKOPhaseGenerieren(phase naechstePhase: String) async {
        guard let turnierRecord else { return }
        let ref = CKRecord.Reference(recordID: turnierRecord.recordID, action: .none)

        // Gewinner der aktuellen Phase ermitteln
        let gewinnerIDs = aktuelleKOSpiele
            .filter { $0.istAbgeschlossen && !$0.gewinnerID.isEmpty }
            .map(\.gewinnerID)

        let paarungen = WMTurnierEngine.koSpieleGenerieren(
            teamIDs: gewinnerIDs,
            phase: naechstePhase,
            tischAnzahl: tischAnzahl
        )

        var spielCKRecords: [CKRecord] = []
        for paarung in paarungen {
            let spielRecord = CKRecord(recordType: "BPSpiel")
            spielRecord["turnierRef"] = ref
            spielRecord["team1ID"] = paarung.team1ID as CKRecordValue
            spielRecord["team2ID"] = paarung.team2ID as CKRecordValue
            spielRecord["gewinnerID"] = "" as CKRecordValue
            spielRecord["becherDifferenz"] = 0 as CKRecordValue
            spielRecord["runde"] = 0 as CKRecordValue
            spielRecord["tischNummer"] = paarung.tischNummer as CKRecordValue
            spielRecord["istAbgeschlossen"] = 0 as CKRecordValue
            spielRecord["phase"] = paarung.phase as CKRecordValue
            spielCKRecords.append(spielRecord)
        }

        do {
            try await cloud.speichereSpiele(spielCKRecords)
            spielRecords.append(contentsOf: spielCKRecords)

            let neuePhase = TurnierPhase(rawValue: naechstePhase) ?? .halbfinale
            phase = neuePhase
            turnierRecord["status"] = neuePhase.rawValue as CKRecordValue
            self.turnierRecord = try await cloud.aktualisiereTurnier(turnierRecord)

            benachrichtigungenSenden(fuerSpiele: aktuelleKOSpiele)
        } catch {
            fehlerNachricht = "Fehler: \(error.localizedDescription)"
        }
    }

    private func finaleUndPlatz3Generieren() async {
        guard let turnierRecord else { return }
        let ref = CKRecord.Reference(recordID: turnierRecord.recordID, action: .none)

        let hfSpiele = alleSpiele.filter { $0.phase == "halbfinale" && $0.istAbgeschlossen }
        let gewinnerIDs = hfSpiele.map(\.gewinnerID)
        let verliererIDs = hfSpiele.map(\.verliererID)

        var spielCKRecords: [CKRecord] = []

        // Finale
        if gewinnerIDs.count >= 2 {
            let finaleRecord = CKRecord(recordType: "BPSpiel")
            finaleRecord["turnierRef"] = ref
            finaleRecord["team1ID"] = gewinnerIDs[0] as CKRecordValue
            finaleRecord["team2ID"] = gewinnerIDs[1] as CKRecordValue
            finaleRecord["gewinnerID"] = "" as CKRecordValue
            finaleRecord["becherDifferenz"] = 0 as CKRecordValue
            finaleRecord["runde"] = 0 as CKRecordValue
            finaleRecord["tischNummer"] = 1 as CKRecordValue
            finaleRecord["istAbgeschlossen"] = 0 as CKRecordValue
            finaleRecord["phase"] = "finale" as CKRecordValue
            spielCKRecords.append(finaleRecord)
        }

        // Spiel um Platz 3
        if verliererIDs.count >= 2 {
            let platz3Record = CKRecord(recordType: "BPSpiel")
            platz3Record["turnierRef"] = ref
            platz3Record["team1ID"] = verliererIDs[0] as CKRecordValue
            platz3Record["team2ID"] = verliererIDs[1] as CKRecordValue
            platz3Record["gewinnerID"] = "" as CKRecordValue
            platz3Record["becherDifferenz"] = 0 as CKRecordValue
            platz3Record["runde"] = 0 as CKRecordValue
            platz3Record["tischNummer"] = 2 as CKRecordValue
            platz3Record["istAbgeschlossen"] = 0 as CKRecordValue
            platz3Record["phase"] = "platz3" as CKRecordValue
            spielCKRecords.append(platz3Record)
        }

        do {
            try await cloud.speichereSpiele(spielCKRecords)
            spielRecords.append(contentsOf: spielCKRecords)

            phase = .finale
            turnierRecord["status"] = TurnierPhase.finale.rawValue as CKRecordValue
            self.turnierRecord = try await cloud.aktualisiereTurnier(turnierRecord)

            let finaleSpiele = alleSpiele.filter { $0.phase == "finale" || $0.phase == "platz3" }
            benachrichtigungenSenden(fuerSpiele: finaleSpiele)
        } catch {
            fehlerNachricht = "Fehler: \(error.localizedDescription)"
        }
    }

    private func pruefeFinale() async {
        let finaleSpiele = alleSpiele.filter { $0.phase == "finale" || $0.phase == "platz3" }
        let alleFertig = finaleSpiele.allSatisfy(\.istAbgeschlossen)

        guard alleFertig else { return }
        await turnierBeenden()
    }

    // MARK: - Turnier beenden

    func turnierBeenden() async {
        guard let turnierRecord else { return }
        turnierRecord["status"] = TurnierPhase.beendet.rawValue as CKRecordValue

        do {
            self.turnierRecord = try await cloud.aktualisiereTurnier(turnierRecord)
            phase = .beendet

            if let finale = finaleSpiel, let gewinner = teamDaten(fuerID: finale.gewinnerID) {
                NotificationService.scheduleTournamentEndNotification(winnerTeamName: gewinner.anzeigeName)
            }

            // Turnier-Historie speichern
            speichereTurnierHistorie()
        } catch {
            fehlerNachricht = "Fehler beim Beenden: \(error.localizedDescription)"
        }
    }

    // MARK: - Profil & Historie

    private func aktualisiereProfilNachSpiel(istSieg: Bool, becherDiff: Int) {
        guard var profil = SpielerProfil.laden() else { return }
        if istSieg {
            profil.siege += 1
            profil.becherDifferenz += becherDiff
        } else {
            profil.niederlagen += 1
            profil.becherDifferenz -= becherDiff
        }
        profil.speichern()
    }

    private func speichereTurnierHistorie() {
        guard var profil = SpielerProfil.laden(),
              let eigenesTeam = eigenerGeraeteIDInTeam else { return }

        let istGewinner = finaleSpiel?.gewinnerID == eigenesTeam.id
        if istGewinner {
            profil.turnierSiege += 1
            profil.speichern()
        }

        let partner: String
        if eigenesTeam.spieler1GeraeteID == geraeteID {
            partner = eigenesTeam.spieler2Name
        } else {
            partner = eigenesTeam.spieler1Name
        }

        let eintrag = TurnierHistorie(
            turnierName: turnierName,
            teampartner: partner,
            siege: eigenesTeam.siege,
            niederlagen: eigenesTeam.niederlagen,
            becherDifferenz: eigenesTeam.becherDifferenz,
            istGewinner: istGewinner,
            anzahlTeams: teams.count
        )
        TurnierHistorie.hinzufuegen(eintrag)
    }

    // MARK: - Benachrichtigungen

    private func benachrichtigungenSenden(fuerSpiele spiele: [SpielDaten]) {
        for spiel in spiele where !spiel.istAbgeschlossen {
            if let t1 = teamDaten(fuerID: spiel.team1ID) {
                NotificationService.scheduleMatchNotification(teamName: t1.anzeigeName, tableNumber: spiel.tischNummer)
            }
            if let t2 = teamDaten(fuerID: spiel.team2ID) {
                NotificationService.scheduleMatchNotification(teamName: t2.anzeigeName, tableNumber: spiel.tischNummer, delaySeconds: 2)
            }
        }
    }

    // MARK: - Einstellungen aktualisieren (Gastgeber)

    func einstellungenAktualisieren() async {
        guard istGastgeber, let turnierRecord else { return }
        turnierRecord["tischAnzahl"] = tischAnzahl as CKRecordValue
        turnierRecord["becherProSeite"] = becherProSeite as CKRecordValue

        do {
            self.turnierRecord = try await cloud.aktualisiereTurnier(turnierRecord)
        } catch {
            fehlerNachricht = "Fehler beim Speichern der Einstellungen"
        }
    }

    // MARK: - Zurücksetzen

    func zuruecksetzen() {
        stoppePolling()
        if !lobbyCode.isEmpty {
            Task {
                await cloud.entferneAbonnements(subscriptionID: lobbyCode)
            }
        }
        turnierRecord = nil
        spielerRecords = []
        teamRecords = []
        spielRecords = []
        lobbyCode = ""
        aktuellerSpieltag = 1
        phase = .lobby
        istGastgeber = false
        istBeigetreten = false
        fehlerNachricht = nil
    }
}

// MARK: - Datenstrukturen aus CKRecord

struct TeamDaten: Identifiable, Hashable {
    let id: String
    let spieler1Name: String
    let spieler2Name: String
    let spieler1GeraeteID: String
    let spieler2GeraeteID: String
    let siege: Int
    let niederlagen: Int
    let becherDifferenz: Int
    let punkte: Int
    let gegnerIDs: [String]
    let gruppe: Int

    init(record: CKRecord) {
        self.id = record.recordID.recordName
        self.spieler1Name = record["spieler1Name"] as? String ?? ""
        self.spieler2Name = record["spieler2Name"] as? String ?? ""
        self.spieler1GeraeteID = record["spieler1GeraeteID"] as? String ?? ""
        self.spieler2GeraeteID = record["spieler2GeraeteID"] as? String ?? ""
        self.siege = record["siege"] as? Int ?? 0
        self.niederlagen = record["niederlagen"] as? Int ?? 0
        self.becherDifferenz = record["becherDifferenz"] as? Int ?? 0
        self.punkte = record["punkte"] as? Int ?? 0
        let gegnerStr = record["gegnerIDs"] as? String ?? ""
        self.gegnerIDs = gegnerStr.isEmpty ? [] : gegnerStr.components(separatedBy: ",")
        self.gruppe = record["gruppe"] as? Int ?? 0
    }

    var anzeigeName: String { "\(spieler1Name) & \(spieler2Name)" }
    var gesamtSpiele: Int { siege + niederlagen }

    static func == (lhs: TeamDaten, rhs: TeamDaten) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct SpielDaten: Identifiable {
    let id: String
    let team1ID: String
    let team2ID: String
    let gewinnerID: String
    let becherDifferenz: Int
    let runde: Int
    let tischNummer: Int
    let istAbgeschlossen: Bool
    let phase: String

    init(record: CKRecord) {
        self.id = record.recordID.recordName
        self.team1ID = record["team1ID"] as? String ?? ""
        self.team2ID = record["team2ID"] as? String ?? ""
        self.gewinnerID = record["gewinnerID"] as? String ?? ""
        self.becherDifferenz = record["becherDifferenz"] as? Int ?? 0
        self.runde = record["runde"] as? Int ?? 0
        self.tischNummer = record["tischNummer"] as? Int ?? 0
        self.istAbgeschlossen = (record["istAbgeschlossen"] as? Int ?? 0) == 1
        self.phase = record["phase"] as? String ?? "gruppenphase"
    }

    var verliererID: String {
        guard !gewinnerID.isEmpty else { return "" }
        return gewinnerID == team1ID ? team2ID : team1ID
    }
}
