import CloudKit
import Foundation

final class CloudKitService {
    static let shared = CloudKitService()

    let container = CKContainer(identifier: "iCloud.com.runeschilling.beerpong")
    var publicDB: CKDatabase { container.publicCloudDatabase }

    private init() {}

    // MARK: - Turnier

    func erstelleTurnier(_ turnier: CKRecord) async throws {
        try await publicDB.save(turnier)
    }

    func ladeTurnier(lobbyCode: String) async throws -> CKRecord? {
        let predicate = NSPredicate(format: "lobbyCode == %@", lobbyCode)
        let query = CKQuery(recordType: "BPTurnier", predicate: predicate)
        let (results, _) = try await publicDB.records(matching: query, resultsLimit: 1)
        return try results.first?.1.get()
    }

    func aktualisiereTurnier(_ record: CKRecord) async throws -> CKRecord {
        try await publicDB.save(record)
    }

    // MARK: - Spieler in Lobby

    func spielerBeitreten(turnierRef: CKRecord.Reference, name: String, geraeteID: String) async throws -> CKRecord {
        let record = CKRecord(recordType: "BPSpieler")
        record["turnierRef"] = turnierRef
        record["name"] = name as CKRecordValue
        record["geraeteID"] = geraeteID as CKRecordValue
        return try await publicDB.save(record)
    }

    func ladeSpieler(turnierRef: CKRecord.Reference) async throws -> [CKRecord] {
        let predicate = NSPredicate(format: "turnierRef == %@", turnierRef)
        let query = CKQuery(recordType: "BPSpieler", predicate: predicate)
        let (results, _) = try await publicDB.records(matching: query, resultsLimit: 100)
        return results.compactMap { try? $0.1.get() }
    }

    func entferneSpieler(_ recordID: CKRecord.ID) async throws {
        try await publicDB.deleteRecord(withID: recordID)
    }

    // MARK: - Teams

    func speichereTeams(_ teams: [CKRecord]) async throws {
        let operation = CKModifyRecordsOperation(recordsToSave: teams, recordIDsToDelete: nil)
        operation.savePolicy = .changedKeys
        operation.isAtomic = false
        try await publicDB.modifyRecords(saving: teams, deleting: [], savePolicy: .changedKeys)
    }

    func ladeTeams(turnierRef: CKRecord.Reference) async throws -> [CKRecord] {
        let predicate = NSPredicate(format: "turnierRef == %@", turnierRef)
        let query = CKQuery(recordType: "BPTeam", predicate: predicate)
        let (results, _) = try await publicDB.records(matching: query, resultsLimit: 100)
        return results.compactMap { try? $0.1.get() }
    }

    func aktualisiereTeam(_ record: CKRecord) async throws -> CKRecord {
        try await publicDB.save(record)
    }

    // MARK: - Spiele

    func speichereSpiele(_ spiele: [CKRecord]) async throws {
        try await publicDB.modifyRecords(saving: spiele, deleting: [], savePolicy: .changedKeys)
    }

    func ladeSpiele(turnierRef: CKRecord.Reference) async throws -> [CKRecord] {
        let predicate = NSPredicate(format: "turnierRef == %@", turnierRef)
        let query = CKQuery(recordType: "BPSpiel", predicate: predicate)
        query.sortDescriptors = [NSSortDescriptor(key: "runde", ascending: true)]
        let (results, _) = try await publicDB.records(matching: query, resultsLimit: 200)
        return results.compactMap { try? $0.1.get() }
    }

    func aktualisiereSpiel(_ record: CKRecord) async throws -> CKRecord {
        try await publicDB.save(record)
    }

    // MARK: - Abonnements für Echtzeit-Updates

    func abonniereAenderungen(turnierRecordID: CKRecord.ID, subscriptionID: String) async throws {
        let predicate = NSPredicate(format: "turnierRef == %@", CKRecord.Reference(recordID: turnierRecordID, action: .none))

        let spielerAbo = CKQuerySubscription(
            recordType: "BPSpieler",
            predicate: predicate,
            subscriptionID: "\(subscriptionID)_spieler",
            options: [.firesOnRecordCreation, .firesOnRecordDeletion]
        )
        spielerAbo.notificationInfo = benachrichtigungsInfo(titel: "Neuer Spieler", text: "Jemand ist der Lobby beigetreten")

        let spielAbo = CKQuerySubscription(
            recordType: "BPSpiel",
            predicate: predicate,
            subscriptionID: "\(subscriptionID)_spiel",
            options: [.firesOnRecordUpdate, .firesOnRecordCreation]
        )
        spielAbo.notificationInfo = benachrichtigungsInfo(titel: "Spielupdate", text: "Ein Ergebnis wurde eingetragen")

        let turnierPredicate = NSPredicate(format: "recordID == %@", turnierRecordID)
        let turnierAbo = CKQuerySubscription(
            recordType: "BPTurnier",
            predicate: turnierPredicate,
            subscriptionID: "\(subscriptionID)_turnier",
            options: [.firesOnRecordUpdate]
        )
        turnierAbo.notificationInfo = benachrichtigungsInfo(titel: "Turnierupdate", text: "Das Turnier wurde aktualisiert")

        try await publicDB.modifySubscriptions(saving: [spielerAbo, spielAbo, turnierAbo], deleting: [])
    }

    func entferneAbonnements(subscriptionID: String) async {
        let ids = ["\(subscriptionID)_spieler", "\(subscriptionID)_spiel", "\(subscriptionID)_turnier"]
        try? await publicDB.modifySubscriptions(saving: [], deleting: ids)
    }

    private func benachrichtigungsInfo(titel: String, text: String) -> CKSubscription.NotificationInfo {
        let info = CKSubscription.NotificationInfo()
        info.title = titel
        info.alertBody = text
        info.shouldSendContentAvailable = true
        info.shouldBadge = false
        info.soundName = "default"
        return info
    }

    // MARK: - Hilfsfunktionen

    func geraeteID() -> String {
        if let gespeichert = UserDefaults.standard.string(forKey: "bp_geraete_id") {
            return gespeichert
        }
        let neu = UUID().uuidString
        UserDefaults.standard.set(neu, forKey: "bp_geraete_id")
        return neu
    }
}
