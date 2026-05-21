import SwiftUI

struct LobbyView: View {
    @Environment(TournamentManager.self) private var manager
    @State private var showQR = false

    var body: some View {
        @Bindable var mgr = manager

        NavigationStack {
            List {
                Section {
                    VStack(spacing: 12) {
                        Text(manager.lobbyCode)
                            .font(.system(size: 40, weight: .black, design: .monospaced))
                            .foregroundStyle(.orange)
                            .tracking(8)

                        Button {
                            showQR = true
                        } label: {
                            Label("QR-Code anzeigen", systemImage: "qrcode")
                        }

                        Text("Teile diesen Code mit allen Spielern")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                } header: {
                    Text("Lobby-Code")
                }

                if manager.istGastgeber {
                    Section("Einstellungen") {
                        Stepper("Tische: \(mgr.tischAnzahl)", value: $mgr.tischAnzahl, in: 1...20)
                        Stepper("Becher pro Seite: \(mgr.becherProSeite)", value: $mgr.becherProSeite, in: 1...15)
                    }
                    .onChange(of: manager.tischAnzahl) { _, _ in
                        Task { await manager.einstellungenAktualisieren() }
                    }
                    .onChange(of: manager.becherProSeite) { _, _ in
                        Task { await manager.einstellungenAktualisieren() }
                    }

                    Section {
                        HStack {
                            Image(systemName: "info.circle")
                                .foregroundStyle(.orange)
                            Text("WM-Format: Gruppenphase → KO-Runde → Finale")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Section("Einstellungen") {
                        LabeledContent("Tische", value: "\(manager.tischAnzahl)")
                        LabeledContent("Becher pro Seite", value: "\(manager.becherProSeite)")
                        LabeledContent("Modus", value: "WM-Format")
                    }
                }

                Section {
                    ForEach(manager.spielerRecords, id: \.recordID) { spieler in
                        let name = spieler["name"] as? String ?? "?"
                        let istGastgeber = name == (manager.turnierRecord?["gastgeberName"] as? String ?? "")

                        HStack {
                            Image(systemName: istGastgeber ? "star.fill" : "person.fill")
                                .foregroundStyle(istGastgeber ? .orange : .secondary)
                            Text(name)
                                .font(.body)
                            if istGastgeber {
                                Spacer()
                                Text("Gastgeber")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("Spieler (\(manager.spielerRecords.count))")
                } footer: {
                    if !manager.hatGenugSpieler {
                        Text("Mindestens 4 Spieler nötig (gerade Anzahl)")
                            .foregroundStyle(.red)
                    }
                }

                if manager.istGastgeber {
                    Section {
                        Button {
                            Task {
                                _ = await manager.teamsAuslosen()
                            }
                        } label: {
                            Label("Teams auslosen", systemImage: "dice.fill")
                                .frame(maxWidth: .infinity)
                                .font(.headline)
                                .foregroundStyle(.white)
                        }
                        .listRowBackground(
                            manager.hatGenugSpieler
                                ? Color.orange
                                : Color.gray.opacity(0.3)
                        )
                        .disabled(!manager.hatGenugSpieler)
                    }
                } else {
                    Section {
                        HStack {
                            Spacer()
                            VStack(spacing: 8) {
                                ProgressView()
                                Text("Warte auf den Gastgeber...")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.vertical)
                    }
                }

                if let fehler = manager.fehlerNachricht {
                    Section {
                        Text(fehler)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }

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
            .refreshable {
                await manager.datenAktualisieren()
            }
            .sheet(isPresented: $showQR) {
                QRCodeView(code: manager.lobbyCode)
            }
        }
    }
}
