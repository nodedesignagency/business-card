import SwiftUI

struct CardBack: View {
    let profile: Profile
    let code: QRCode?

    @Environment(\.openURL) private var openURL

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.stock

            if let code {
                QRPrint(code: code)
                    .fill(Color.ink)
                    .frame(width: 248, height: 248)
                    .offset(x: 26, y: 52)
                    .accessibilityElement()
                    .accessibilityLabel("QR code with my contact details")
            }

            Text("Scan to save my contact")
                .font(.label(13))
                .foregroundStyle(Color.ink)
                .offset(x: 26, y: 306)

            VStack(spacing: 0) {
                row(profile.email, "Email") { open("mailto:\(profile.email)") }
                row(profile.phoneLabel, "Call") { open("tel:\(profile.phone)") }
                row(profile.websiteLabel, "Visit") { openURL(profile.website) }
                ShareLink(item: ContactFile(profile), preview: SharePreview(profile.fullName)) {
                    RowLabel(title: "Send my card", action: "Share")
                }
                .foregroundStyle(Color.red)
            }
            .buttonStyle(InkButtonStyle())
            .frame(width: 248)
            .offset(x: 26, y: 330)
        }
    }

    private func row(_ title: String, _ action: String, perform: @escaping () -> Void) -> some View {
        Button(action: perform) { RowLabel(title: title, action: action) }
            .foregroundStyle(Color.ink)
    }

    private func open(_ address: String) {
        if let url = URL(string: address) { openURL(url) }
    }
}

private struct RowLabel: View {
    let title: String
    let action: String

    var body: some View {
        HStack {
            Text(verbatim: title)
                .font(.headline(25))
                .minimumScaleFactor(0.6)
            Spacer(minLength: 8)
            Text(verbatim: action)
                .font(.label(13))
        }
        .lineLimit(1)
        .frame(height: 33)
        .overlay(alignment: .top) {
            Color.ink.frame(height: 1.25)
        }
        .contentShape(.rect)
    }
}

/// Fades like ink under a thumb, the moment it lands.
private struct InkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.45 : 1)
    }
}

/// The code as one vector shape, so it stays sharp at any angle.
private struct QRPrint: Shape {
    let code: QRCode

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let module = min(rect.width, rect.height) / Double(code.size)
        for row in 0..<code.size {
            for column in 0..<code.size where code[row, column] {
                // A hair over full size, so neighbouring modules don't show a seam.
                path.addRect(CGRect(
                    x: rect.minX + Double(column) * module - 0.1,
                    y: rect.minY + Double(row) * module - 0.1,
                    width: module + 0.2, height: module + 0.2
                ))
            }
        }
        return path
    }
}
