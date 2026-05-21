import SwiftUI

struct CreateTournamentView: View {
    @Environment(TournamentManager.self) private var manager
    @State private var name = ""
    @State private var turnierName = "BeerPong Turnier"
    @State private var beitretenCode = ""
    @State private var modus: ErstellModus = .erstellen

    enum ErstellModus {
        case erstellen, beitreten
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Modus-Picker
                Picker("Modus", selection: $modus) {
                    Text("Erstellen").tag(ErstellModus.erstellen)
                    Text("Beitreten").tag(ErstellModus.beitreten)
                }
                .pickerStyle(.segmented)
                .padding()

                Form {
                    if modus == .erstellen {
                        erstellenFormular
                    } else {
                        beitretenFormular
                    }

                    if let fehler = manager.fehlerNachricht {
                        Section {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.red)
                                Text(fehler)
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        }
                    }
                }
            }
            .navigationTitle("BeerPong Turnier")
        }
    }

    @ViewBuilder
    private var erstellenFormular: some View {
        Section("Deine Daten") {
            TextField("Dein Name", text: $name)
                .textContentType(.name)
                .autocorrectionDisabled()

            TextField("Turniername", text: $turnierName)
        }

        Section {
            Button {
                let trimmedName = name.trimmingCharacters(in: .whitespaces)
                guard !trimmedName.isEmpty else { return }
                manager.eigenerName = trimmedName
                manager.turnierName = turnierName.isEmpty ? "BeerPong Turnier" : turnierName
                Task {
                    await manager.turnierErstellen()
                }
            } label: {
                HStack {
                    Spacer()
                    if manager.ladeVorgang {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Label("Lobby erstellen", systemImage: "plus.circle.fill")
                    }
                    Spacer()
                }
                .font(.headline)
                .foregroundStyle(.white)
            }
            .listRowBackground(
                name.trimmingCharacters(in: .whitespaces).isEmpty || manager.ladeVorgang
                    ? Color.gray.opacity(0.3)
                    : Color.orange
            )
            .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || manager.ladeVorgang)
        }
    }

    @ViewBuilder
    private var beitretenFormular: some View {
        Section("Deine Daten") {
            TextField("Dein Name", text: $name)
                .textContentType(.name)
                .autocorrectionDisabled()
        }

        Section("Lobby-Code") {
            TextField("z.B. ABC123", text: $beitretenCode)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .font(.title2.monospaced())
                .multilineTextAlignment(.center)
        }

        Section {
            Text("Frage den Gastgeber nach dem 6-stelligen Code oder scanne den QR-Code.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }

        Section {
            Button {
                let trimmedName = name.trimmingCharacters(in: .whitespaces)
                let trimmedCode = beitretenCode.trimmingCharacters(in: .whitespaces).uppercased()
                guard !trimmedName.isEmpty, trimmedCode.count >= 6 else { return }
                manager.eigenerName = trimmedName
                Task {
                    await manager.turnierBeitreten(code: trimmedCode)
                }
            } label: {
                HStack {
                    Spacer()
                    if manager.ladeVorgang {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Label("Beitreten", systemImage: "arrow.right.circle.fill")
                    }
                    Spacer()
                }
                .font(.headline)
                .foregroundStyle(.white)
            }
            .listRowBackground(
                name.trimmingCharacters(in: .whitespaces).isEmpty || beitretenCode.count < 6 || manager.ladeVorgang
                    ? Color.gray.opacity(0.3)
                    : Color.orange
            )
            .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || beitretenCode.count < 6 || manager.ladeVorgang)
        }
    }
}
