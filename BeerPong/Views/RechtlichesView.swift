import SwiftUI

struct RechtlichesView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "doc.text.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.orange)
                        Text("Rechtliche Informationen")
                            .font(.title2.bold())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
                    .listRowBackground(Color.clear)
                }

                // MARK: - EULA
                Section("Endbenutzer-Lizenzvereinbarung (EULA)") {
                    VStack(alignment: .leading, spacing: 12) {
                        RechtAbsatz(
                            titel: "1. Lizenzgewaehrung",
                            text: "Der Entwickler gewaehrt Ihnen eine eingeschraenkte, nicht-exklusive, nicht uebertragbare Lizenz zur Nutzung der BeerPong-App auf Ihren persoenlichen Geraeten."
                        )

                        RechtAbsatz(
                            titel: "2. Nutzungsbedingungen",
                            text: "Die App dient ausschliesslich der Organisation von Beer Pong Turnieren im privaten Rahmen. Die Nutzung erfolgt auf eigene Verantwortung. Der verantwortungsvolle Umgang mit Alkohol liegt in der Verantwortung der Nutzer."
                        )

                        RechtAbsatz(
                            titel: "3. Altersbeschraenkung",
                            text: "Die Nutzung der App ist nur fuer Personen ab 16 Jahren gestattet. Der Konsum von Alkohol ist nur fuer Personen ab dem gesetzlichen Mindestalter erlaubt."
                        )

                        RechtAbsatz(
                            titel: "4. Geistiges Eigentum",
                            text: "Alle Rechte an der App, einschliesslich Design, Code und Inhalte, verbleiben beim Entwickler. Der Quellcode ist auf GitHub unter der jeweiligen Lizenz verfuegbar."
                        )

                        RechtAbsatz(
                            titel: "5. Haftungsausschluss",
                            text: "Die App wird ohne jegliche Gewaehrleistung bereitgestellt. Der Entwickler haftet nicht fuer Schaeden, die durch die Nutzung der App entstehen. Dies umfasst insbesondere gesundheitliche Schaeden durch Alkoholkonsum."
                        )

                        RechtAbsatz(
                            titel: "6. Aenderungen",
                            text: "Der Entwickler behaelt sich das Recht vor, diese Bedingungen jederzeit zu aendern. Aenderungen werden in der App und auf GitHub veroeffentlicht."
                        )
                    }
                    .padding(.vertical, 4)
                }

                // MARK: - Datenschutz
                Section("Datenschutzerklaerung") {
                    VStack(alignment: .leading, spacing: 12) {
                        RechtAbsatz(
                            titel: "1. Verantwortlicher",
                            text: "Rune Schilling\nKontakt ueber GitHub: github.com/rune1501-source"
                        )

                        RechtAbsatz(
                            titel: "2. Erhobene Daten",
                            text: "Die App erhebt und speichert folgende Daten:\n- Spielername (lokal auf dem Geraet)\n- Turnierergebnisse und Statistiken (lokal)\n- Profilbild (lokal auf dem Geraet)\n- Turnierdaten waehrend eines aktiven Turniers (Apple iCloud/CloudKit)"
                        )

                        RechtAbsatz(
                            titel: "3. Lokale Datenspeicherung",
                            text: "Profilname, Statistiken und Profilbild werden ausschliesslich lokal auf Ihrem Geraet gespeichert (UserDefaults und Dateisystem). Diese Daten verlassen Ihr Geraet nicht."
                        )

                        RechtAbsatz(
                            titel: "4. CloudKit / iCloud",
                            text: "Waehrend eines aktiven Turniers werden Turnierdaten (Spielernamen, Teamnamen, Spielergebnisse) ueber Apple CloudKit synchronisiert. Diese Daten werden in Apples iCloud-Infrastruktur gespeichert und unterliegen Apples Datenschutzrichtlinien. Die Daten sind nur fuer Turnierteilnehmer mit dem Lobby-Code zugaenglich."
                        )

                        RechtAbsatz(
                            titel: "5. Push-Benachrichtigungen",
                            text: "Die App nutzt lokale Push-Benachrichtigungen, um Teams ueber anstehende Spiele zu informieren. Es werden keine Daten an externe Push-Dienste gesendet."
                        )

                        RechtAbsatz(
                            titel: "6. Keine Weitergabe an Dritte",
                            text: "Es werden keine personenbezogenen Daten an Dritte weitergegeben, verkauft oder fuer Werbezwecke verwendet. Es werden keine Analytics- oder Tracking-Dienste eingesetzt."
                        )

                        RechtAbsatz(
                            titel: "7. Fotozugriff",
                            text: "Die App fragt optional nach Zugriff auf Ihre Fotobibliothek, um ein Profilbild festzulegen. Das ausgewaehlte Bild wird ausschliesslich lokal auf Ihrem Geraet gespeichert."
                        )

                        RechtAbsatz(
                            titel: "8. Datenlöschung",
                            text: "Sie koennen jederzeit alle lokal gespeicherten Daten loeschen, indem Sie Ihr Profil in der App zuruecksetzen. Turnierdaten in CloudKit werden nach Turnierablauf nicht dauerhaft gespeichert."
                        )

                        RechtAbsatz(
                            titel: "9. Ihre Rechte (DSGVO)",
                            text: "Sie haben das Recht auf Auskunft, Berichtigung, Löschung und Einschraenkung der Verarbeitung Ihrer personenbezogenen Daten. Kontaktieren Sie uns ueber GitHub fuer entsprechende Anfragen."
                        )
                    }
                    .padding(.vertical, 4)
                }

                // MARK: - Open Source
                Section("Open Source") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Diese App ist Open Source und auf GitHub verfuegbar.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Link(destination: URL(string: "https://github.com/rune1501-source/BeerPong")!) {
                            HStack {
                                Image(systemName: "chevron.left.forwardslash.chevron.right")
                                    .foregroundStyle(.orange)
                                Text("github.com/rune1501-source/BeerPong")
                                    .font(.subheadline)
                                Spacer()
                                Image(systemName: "arrow.up.right.square")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Text("Stand: Mai 2026")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Rechtliches")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") {
                        dismiss()
                    }
                    .foregroundStyle(.orange)
                }
            }
        }
    }
}

// MARK: - Hilfs-View

struct RechtAbsatz: View {
    let titel: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titel)
                .font(.subheadline.bold())
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
