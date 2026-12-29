import SwiftUI

struct ContactEnd: View {
    let profile: Profile
    let canTap: () -> Bool

    var body: some View {
        VStack(spacing: 9) {
            ContactRow(label: "Write", value: profile.email, url: URL(string: "mailto:\(profile.email)"), canTap: canTap)
            ContactRow(label: "Call", value: profile.phoneLabel, url: URL(string: "tel:\(profile.phone)"), canTap: canTap)
            ContactRow(label: "Visit", value: profile.websiteLabel, url: profile.website, canTap: canTap)
        }
        .frame(width: 236)
        .at(68, 14)
    }
}

private struct ContactRow: View {
    let label: String
    let value: String
    let url: URL?
    let canTap: () -> Bool

    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            if canTap(), let url { openURL(url) }
        } label: {
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: label)
                    .font(.bold(14))
                    .foregroundStyle(Color(hex: 0x1A25B0))
                Text(verbatim: value)
                    .font(.bold(18))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .background(Color(hex: 0xCFE0FF), in: .rect(cornerRadius: 14))
        }
        .buttonStyle(PressedButtonStyle())
        .accessibilityAddTraits(.isLink)
    }
}

struct SocialsEnd: View {
    let socials: [Profile.Social]
    let canTap: () -> Bool

    @Environment(\.openURL) private var openURL

    var body: some View {
        ZStack(alignment: .topLeading) {
            Lettering(text: "Follow along", size: 27, width: 236)
                .at(70, 16)

            VStack(alignment: .leading, spacing: 0) {
                ForEach(socials.prefix(3), id: \.name) { social in
                    Button {
                        if canTap() { openURL(social.url) }
                    } label: {
                        HStack(spacing: 10) {
                            Text(verbatim: social.name)
                                .frame(width: 92, alignment: .leading)
                                .opacity(0.72)
                            Text(verbatim: social.handle)
                                .font(.bold(18))
                        }
                        .font(.body(18))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(width: 236, height: 48, alignment: .leading)
                        .contentShape(.rect)
                    }
                    .buttonStyle(PressedButtonStyle())
                    .accessibilityAddTraits(.isLink)
                }
            }
            .at(70, 60)
        }
        .foregroundStyle(Color.ink)
    }
}

/// Responds the moment a finger lands, not when it lifts.
struct PressedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.965 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isPressed)
    }
}
