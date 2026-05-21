import SwiftUI
import PhotosUI

struct ProfileView: View {
    @State private var profil: SpielerProfil? = SpielerProfil.laden()
    @State private var historien: [TurnierHistorie] = TurnierHistorie.alleHistorien()
    @State private var profilbild: UIImage? = SpielerProfil.profilbildLaden()
    @State private var ausgewaehltesFoto: PhotosPickerItem?
    @State private var zeigeRechtliches = false

    var body: some View {
        NavigationStack {
            if let profil {
                profilAnzeige(profil: profil)
            } else {
                profilErstellen
            }
        }
    }

    // MARK: - Profil erstellen

    private var profilErstellen: some View {
        ProfilErstellenView { neuesProfil in
            profil = neuesProfil
        }
    }

    // MARK: - Profil Anzeige

    private func profilAnzeige(profil: SpielerProfil) -> some View {
        List {
            Section {
                VStack(spacing: 12) {
                    // Profilbild mit PhotosPicker
                    PhotosPicker(selection: $ausgewaehltesFoto, matching: .images) {
                        ZStack(alignment: .bottomTrailing) {
                            if let profilbild {
                                Image(uiImage: profilbild)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 100, height: 100)
                                    .clipShape(Circle())
                            } else {
                                ZStack {
                                    Circle()
                                        .fill(.orange.opacity(0.2))
                                        .frame(width: 100, height: 100)

                                    Text(profil.name.prefix(1).uppercased())
                                        .font(.system(size: 44, weight: .bold, design: .rounded))
                                        .foregroundStyle(.orange)
                                }
                            }

                            // Kamera-Badge
                            ZStack {
                                Circle()
                                    .fill(.orange)
                                    .frame(width: 30, height: 30)
                                Image(systemName: "camera.fill")
                                    .font(.caption)
                                    .foregroundStyle(.white)
                            }
                            .offset(x: 4, y: 4)
                        }
                    }
                    .onChange(of: ausgewaehltesFoto) { _, neuesFoto in
                        Task {
                            if let neuesFoto,
                               let data = try? await neuesFoto.loadTransferable(type: Data.self),
                               let uiImage = UIImage(data: data) {
                                let skaliert = skaliereBild(uiImage, maxGroesse: 500)
                                SpielerProfil.profilbildSpeichern(skaliert)
                                profilbild = skaliert
                            }
                        }
                    }

                    Text(profil.name)
                        .font(.title.bold())

                    HStack(spacing: 20) {
                        ProfilBadge(wert: "\(profil.gesamtSpiele)", label: "Spiele", farbe: .blue)
                        ProfilBadge(wert: "\(profil.siege)", label: "Siege", farbe: .green)
                        ProfilBadge(wert: "\(profil.turnierSiege)", label: "Titel", farbe: .orange)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }

            Section("Statistiken") {
                StatZeile(label: "Spiele gesamt", wert: "\(profil.gesamtSpiele)", icon: "gamecontroller.fill", farbe: .blue)
                StatZeile(label: "Siege", wert: "\(profil.siege)", icon: "hand.thumbsup.fill", farbe: .green)
                StatZeile(label: "Niederlagen", wert: "\(profil.niederlagen)", icon: "hand.thumbsdown.fill", farbe: .red)
                StatZeile(label: "Turniersiege", wert: "\(profil.turnierSiege)", icon: "trophy.fill", farbe: .orange)
                StatZeile(label: "Siegquote", wert: String(format: "%.0f%%", profil.siegQuote), icon: "percent", farbe: .purple)
                StatZeile(label: "Becherdifferenz", wert: "\(profil.becherDifferenz > 0 ? "+" : "")\(profil.becherDifferenz)", icon: "cup.and.saucer.fill", farbe: .orange)
            }

            Section("Letzte Turniere") {
                if historien.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "trophy.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary.opacity(0.3))
                        Text("Noch keine Turniere gespielt")
                            .foregroundStyle(.secondary)
                        Text("Starte dein erstes Turnier im Turnier-Tab!")
                            .font(.caption)
                            .foregroundStyle(.secondary.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                } else {
                    ForEach(historien) { eintrag in
                        TurnierZeile(eintrag: eintrag)
                    }
                }
            }

            // Rechtliches
            Section("Rechtliches") {
                Button {
                    zeigeRechtliches = true
                } label: {
                    HStack {
                        Image(systemName: "doc.text")
                            .foregroundStyle(.orange)
                        Text("EULA & Datenschutz")
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Link(destination: URL(string: "https://github.com/rune1501-source/BeerPong")!) {
                    HStack {
                        Image(systemName: "link")
                            .foregroundStyle(.orange)
                        Text("GitHub Repository")
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                Button(role: .destructive) {
                    SpielerProfil.loeschen()
                    self.profil = nil
                    self.profilbild = nil
                } label: {
                    Label("Profil zurücksetzen", systemImage: "trash")
                        .frame(maxWidth: .infinity)
                }
            }

            Section {
                Text("BeerPong v1.0")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("Profil")
        .sheet(isPresented: $zeigeRechtliches) {
            RechtlichesView()
        }
    }

    /// Skaliert ein Bild auf maximal die angegebene Breite/Höhe
    private func skaliereBild(_ image: UIImage, maxGroesse: CGFloat) -> UIImage {
        let groesse = image.size
        let ratio = min(maxGroesse / groesse.width, maxGroesse / groesse.height)
        guard ratio < 1 else { return image }

        let neueGroesse = CGSize(width: groesse.width * ratio, height: groesse.height * ratio)
        let renderer = UIGraphicsImageRenderer(size: neueGroesse)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: neueGroesse))
        }
    }
}

// MARK: - Profil erstellen

struct ProfilErstellenView: View {
    var onErstellt: (SpielerProfil) -> Void
    @State private var name = ""

    var body: some View {
        Form {
            Section {
                VStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.system(size: 60))
                        .foregroundStyle(.orange)

                    Text("Erstelle dein Profil")
                        .font(.title2.bold())

                    Text("Deine Ergebnisse und Statistiken werden hier gespeichert")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .listRowBackground(Color.clear)
            }

            Section("Dein Name") {
                TextField("Name eingeben", text: $name)
                    .textContentType(.name)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .onSubmit {
                        profilErstellen()
                    }
            }

            Section {
                Button {
                    profilErstellen()
                } label: {
                    Text("Profil erstellen")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(.white)
                }
                .listRowBackground(
                    name.trimmingCharacters(in: .whitespaces).isEmpty
                        ? Color.gray.opacity(0.3)
                        : Color.orange
                )
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .navigationTitle("Profil")
    }

    private func profilErstellen() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let neuesProfil = SpielerProfil(name: trimmed)
        neuesProfil.speichern()
        onErstellt(neuesProfil)
    }
}

// MARK: - Hilfs-Views

struct ProfilBadge: View {
    let wert: String
    let label: String
    let farbe: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(wert)
                .font(.title2.bold())
                .foregroundStyle(farbe)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(width: 70)
        .padding(.vertical, 8)
        .background(farbe.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct StatZeile: View {
    let label: String
    let wert: String
    var icon: String = ""
    var farbe: Color = .primary

    var body: some View {
        HStack {
            if !icon.isEmpty {
                Image(systemName: icon)
                    .foregroundStyle(farbe)
                    .frame(width: 24)
            }
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(wert)
                .font(.headline)
                .foregroundStyle(farbe)
        }
    }
}

struct TurnierZeile: View {
    let eintrag: TurnierHistorie

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(eintrag.turnierName)
                    .font(.headline)
                Spacer()
                if eintrag.istGewinner {
                    Image(systemName: "trophy.fill")
                        .foregroundStyle(.yellow)
                }
            }

            HStack {
                Text("mit \(eintrag.teampartner)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(eintrag.datum, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                Label("\(eintrag.siege)S", systemImage: "hand.thumbsup.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
                Label("\(eintrag.niederlagen)N", systemImage: "hand.thumbsdown.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
                Label("\(eintrag.becherDifferenz > 0 ? "+" : "")\(eintrag.becherDifferenz)", systemImage: "cup.and.saucer.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 4)
    }
}
