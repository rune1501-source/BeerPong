import SwiftUI

struct QRCodeView: View {
    let code: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                Spacer()

                Text("Lobby-Code")
                    .font(.title2)
                    .foregroundStyle(.secondary)

                Text(code)
                    .font(.system(size: 48, weight: .black, design: .monospaced))
                    .foregroundStyle(.orange)
                    .tracking(8)

                if let image = QRCodeGenerator.generate(from: "beerpong://join/\(code)") {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 250, height: 250)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(radius: 10)
                }

                Text("Scanne den QR-Code oder gib den Code manuell ein")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)

                Spacer()

                Button {
                    UIPasteboard.general.string = code
                } label: {
                    Label("Code kopieren", systemImage: "doc.on.doc")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.orange)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 30)
                .padding(.bottom, 30)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
    }
}
