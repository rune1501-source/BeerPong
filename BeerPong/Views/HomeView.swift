import SwiftUI

struct HomeView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 30) {
                    Spacer(minLength: 40)

                    Image(systemName: "cup.and.saucer.fill")
                        .font(.system(size: 80))
                        .foregroundStyle(.orange)
                        .shadow(color: .orange.opacity(0.5), radius: 20)

                    Text("BeerPong")
                        .font(.system(size: 48, weight: .black, design: .rounded))
                        .foregroundStyle(.white)

                    Text("Turnier Manager")
                        .font(.title2)
                        .foregroundStyle(.white.opacity(0.7))

                    VStack(spacing: 16) {
                        FeatureRow(icon: "trophy.fill", title: "Schweizer System", subtitle: "Faires Turniersystem für alle")
                        FeatureRow(icon: "qrcode", title: "Lobby per QR-Code", subtitle: "Einfach beitreten")
                        FeatureRow(icon: "circle.grid.cross.fill", title: "Team-Auslosung", subtitle: "Glücksrad")
                        FeatureRow(icon: "bell.fill", title: "Push-Benachrichtigung", subtitle: "Wenn ihr dran seid")
                        FeatureRow(icon: "icloud.fill", title: "Multiplayer", subtitle: "Jeder spielt auf seinem Handy")
                    }
                    .padding(.horizontal)

                    Text("Starte ein Turnier im Turnier-Tab")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.5))
                        .padding(.bottom, 40)
                }
            }
            .background(
                LinearGradient(
                    colors: [.orange.opacity(0.3), .red.opacity(0.2), .black],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
            .navigationTitle("")
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.orange)
                .frame(width: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer()
        }
        .padding()
        .background(.white.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
