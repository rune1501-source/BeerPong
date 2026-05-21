import SwiftUI

struct SpinWheelView: View {
    @Environment(TournamentManager.self) private var manager
    @Environment(\.dismiss) private var dismiss

    @State private var rotation: Double = 0
    @State private var isSpinning = false
    @State private var currentPairIndex = 0
    @State private var drawnTeams: [(String, String)] = []
    @State private var allDrawn = false
    @State private var remainingPlayers: [String] = []
    @State private var selectedPlayer: String?
    @State private var showStartButton = false

    private let colors: [Color] = [
        .red, .orange, .yellow, .green, .blue, .purple, .pink, .mint, .cyan, .teal
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 20) {
                    Text("Team-Auslosung")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)

                    if allDrawn || !manager.teams.isEmpty && drawnTeams.isEmpty {
                        fertigeTeamsListe
                    } else {
                        Text("Paar \(currentPairIndex + 1)")
                            .font(.title3)
                            .foregroundStyle(.orange)

                        if let selected = selectedPlayer {
                            Text("\(selected) spielt mit...")
                                .font(.headline)
                                .foregroundStyle(.white.opacity(0.8))
                        }

                        gluecksrad
                            .frame(width: 300, height: 300)
                            .padding(.vertical, 20)

                        Button {
                            drehen()
                        } label: {
                            Text(selectedPlayer == nil ? "Ersten Spieler drehen" : "Partner drehen")
                                .font(.title3.bold())
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(isSpinning ? Color.gray : Color.orange)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .disabled(isSpinning)
                        .padding(.horizontal, 40)

                        if !drawnTeams.isEmpty {
                            bereitsGelost
                        }
                    }
                }
                .padding()
            }
            .onAppear {
                remainingPlayers = manager.spielerNamen.shuffled()
                if !manager.teams.isEmpty {
                    allDrawn = true
                }
            }
        }
    }

    private var gluecksrad: some View {
        ZStack {
            ForEach(Array(remainingPlayers.enumerated()), id: \.offset) { index, name in
                let sliceAngle = 360.0 / Double(max(remainingPlayers.count, 1))
                let startAngle = Double(index) * sliceAngle

                WheelSlice(
                    startAngle: .degrees(startAngle),
                    endAngle: .degrees(startAngle + sliceAngle),
                    color: colors[index % colors.count],
                    label: name
                )
            }
            .rotationEffect(.degrees(rotation))

            Triangle()
                .fill(.white)
                .frame(width: 20, height: 30)
                .offset(y: -155)
                .shadow(radius: 3)

            Circle()
                .fill(.black)
                .frame(width: 30, height: 30)
                .shadow(radius: 5)
        }
    }

    private var fertigeTeamsListe: some View {
        VStack(spacing: 16) {
            let teamsZumAnzeigen = allDrawn ? drawnTeams : manager.teams.map { ($0.spieler1Name, $0.spieler2Name) }

            ForEach(Array(teamsZumAnzeigen.enumerated()), id: \.offset) { index, team in
                HStack {
                    Text("Team \(index + 1)")
                        .font(.headline)
                        .foregroundStyle(.orange)
                        .frame(width: 70, alignment: .leading)

                    Text("\(team.0) & \(team.1)")
                        .font(.body)
                        .foregroundStyle(.white)

                    Spacer()
                }
                .padding()
                .background(.white.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            Spacer()

            if manager.istGastgeber && allDrawn && drawnTeams.isEmpty == false {
                Button {
                    Task {
                        _ = await manager.teamsAuslosen()
                    }
                } label: {
                    Text("Teams bestätigen & speichern")
                        .font(.title3.bold())
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.orange)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 20)
            }

            if manager.istGastgeber && !manager.teams.isEmpty {
                Button {
                    Task {
                        await manager.turnierStarten()
                    }
                } label: {
                    Text("Turnier starten!")
                        .font(.title3.bold())
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.green)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 20)
            }
        }
        .padding(.horizontal)
    }

    private var bereitsGelost: some View {
        VStack(spacing: 4) {
            Text("Bereits gelost:")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.5))

            ForEach(Array(drawnTeams.enumerated()), id: \.offset) { _, team in
                Text("\(team.0) & \(team.1)")
                    .font(.caption)
                    .foregroundStyle(.orange.opacity(0.8))
            }
        }
    }

    private func drehen() {
        guard !remainingPlayers.isEmpty else { return }
        isSpinning = true

        let extraSpins = Double.random(in: 3...6) * 360
        let targetIndex = Int.random(in: 0..<remainingPlayers.count)
        let sliceAngle = 360.0 / Double(remainingPlayers.count)
        let targetAngle = 360.0 - (Double(targetIndex) * sliceAngle + sliceAngle / 2)

        withAnimation(.easeOut(duration: 3.0)) {
            rotation += extraSpins + targetAngle - rotation.truncatingRemainder(dividingBy: 360)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) {
            let chosen = remainingPlayers[targetIndex]
            remainingPlayers.remove(at: targetIndex)

            if let first = selectedPlayer {
                drawnTeams.append((first, chosen))
                selectedPlayer = nil
                currentPairIndex += 1

                if remainingPlayers.count < 2 {
                    allDrawn = true
                }
            } else {
                selectedPlayer = chosen
            }

            rotation = 0
            isSpinning = false
        }
    }
}

struct WheelSlice: View {
    let startAngle: Angle
    let endAngle: Angle
    let color: Color
    let label: String

    var body: some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: 150, y: 150))
                path.addArc(
                    center: CGPoint(x: 150, y: 150),
                    radius: 140,
                    startAngle: startAngle - .degrees(90),
                    endAngle: endAngle - .degrees(90),
                    clockwise: false
                )
                path.closeSubpath()
            }
            .fill(color.opacity(0.8))

            Path { path in
                path.move(to: CGPoint(x: 150, y: 150))
                path.addArc(
                    center: CGPoint(x: 150, y: 150),
                    radius: 140,
                    startAngle: startAngle - .degrees(90),
                    endAngle: endAngle - .degrees(90),
                    clockwise: false
                )
                path.closeSubpath()
            }
            .stroke(.white.opacity(0.3), lineWidth: 1)

            let midAngle = (startAngle.degrees + endAngle.degrees) / 2 - 90
            let radians = midAngle * .pi / 180
            let textRadius: CGFloat = 90

            Text(label)
                .font(.caption2.bold())
                .foregroundStyle(.white)
                .shadow(radius: 2)
                .position(
                    x: 150 + textRadius * CGFloat(cos(radians)),
                    y: 150 + textRadius * CGFloat(sin(radians))
                )
                .rotationEffect(.degrees(midAngle + 90))
        }
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
