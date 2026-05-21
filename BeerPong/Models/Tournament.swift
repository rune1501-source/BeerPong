import Foundation

// TurnierHistorie und SpielerProfil sind jetzt in Player.swift definiert
// Diese Datei bleibt als Platzhalter für zukünftige Turnier-Konfigurationsmodelle

struct TurnierKonfiguration {
    var gruppenGroesse: Int = 4
    var punkteFuerSieg: Int = 3
    var punkteFuerUnentschieden: Int = 1
    var punkteFuerNiederlage: Int = 0
    var anzahlWeiterkommende: Int = 2

    var hatAchtelfinale: Bool { false } // wird dynamisch berechnet
}
