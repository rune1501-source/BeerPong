import Foundation
import UIKit

struct SpielerProfil: Codable {
    var name: String
    var siege: Int
    var niederlagen: Int
    var turnierSiege: Int
    var becherDifferenz: Int
    var erstelltAm: Date

    init(name: String) {
        self.name = name
        self.siege = 0
        self.niederlagen = 0
        self.turnierSiege = 0
        self.becherDifferenz = 0
        self.erstelltAm = Date()
    }

    var gesamtSpiele: Int { siege + niederlagen }

    var siegQuote: Double {
        guard gesamtSpiele > 0 else { return 0 }
        return Double(siege) / Double(gesamtSpiele) * 100
    }

    // MARK: - UserDefaults Speichern/Laden

    static let storageKey = "bp_spieler_profil"
    static let turnierKey = "bp_turnier_historie"

    func speichern() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: SpielerProfil.storageKey)
        }
    }

    static func laden() -> SpielerProfil? {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(SpielerProfil.self, from: data)
    }

    static func loeschen() {
        UserDefaults.standard.removeObject(forKey: storageKey)
        profilbildLoeschen()
    }

    // MARK: - Profilbild (Dateisystem)

    private static var profilbildURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("profilbild.jpg")
    }

    static func profilbildSpeichern(_ image: UIImage) {
        guard let data = image.jpegData(compressionQuality: 0.8) else { return }
        try? data.write(to: profilbildURL)
    }

    static func profilbildLaden() -> UIImage? {
        guard let data = try? Data(contentsOf: profilbildURL) else { return nil }
        return UIImage(data: data)
    }

    static func profilbildLoeschen() {
        try? FileManager.default.removeItem(at: profilbildURL)
    }

    static var hatProfilbild: Bool {
        FileManager.default.fileExists(atPath: profilbildURL.path)
    }
}

struct TurnierHistorie: Codable, Identifiable {
    var id: UUID
    var turnierName: String
    var datum: Date
    var teampartner: String
    var siege: Int
    var niederlagen: Int
    var becherDifferenz: Int
    var istGewinner: Bool
    var anzahlTeams: Int

    init(turnierName: String, teampartner: String, siege: Int, niederlagen: Int, becherDifferenz: Int, istGewinner: Bool, anzahlTeams: Int) {
        self.id = UUID()
        self.turnierName = turnierName
        self.datum = Date()
        self.teampartner = teampartner
        self.siege = siege
        self.niederlagen = niederlagen
        self.becherDifferenz = becherDifferenz
        self.istGewinner = istGewinner
        self.anzahlTeams = anzahlTeams
    }

    static func alleHistorien() -> [TurnierHistorie] {
        guard let data = UserDefaults.standard.data(forKey: SpielerProfil.turnierKey) else { return [] }
        return (try? JSONDecoder().decode([TurnierHistorie].self, from: data)) ?? []
    }

    static func speichern(_ historien: [TurnierHistorie]) {
        if let data = try? JSONEncoder().encode(historien) {
            UserDefaults.standard.set(data, forKey: SpielerProfil.turnierKey)
        }
    }

    static func hinzufuegen(_ eintrag: TurnierHistorie) {
        var alle = alleHistorien()
        alle.insert(eintrag, at: 0)
        speichern(alle)
    }
}
