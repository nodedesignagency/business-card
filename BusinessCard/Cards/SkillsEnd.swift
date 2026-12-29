import SwiftUI

/// Skills as a hand of cards, scored the way cards are.
struct SkillsEnd: View {
    let skills: [Profile.Skill]

    var body: some View {
        ZStack(alignment: .topLeading) {
            Lettering(text: "Strong hand", size: 27, width: 236)
                .at(70, 16)

            ForEach(Array(skills.prefix(4).enumerated()), id: \.offset) { index, skill in
                MiniCard(skill: skill)
                    .rotationEffect(.degrees((Double(index) - 1.5) * 6))
                    .at(60 + CGFloat(index) * 61, index == 0 || index == 3 ? 98 : 87)
            }
        }
        .foregroundStyle(Color.ink)
    }
}

private struct MiniCard: View {
    let skill: Profile.Skill

    var body: some View {
        VStack(spacing: 5) {
            Lettering(text: "\(skill.rank)", size: 29)
            Pip(suit: .diamonds)
                .fill(Color(hex: 0xE3202E))
                .frame(width: 20, height: 20)
            Text(verbatim: skill.name)
                .font(.bold(14))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 4)
        }
        .frame(width: 63, height: 102)
        .background(.white, in: .rect(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).inset(by: -2.5).strokeBorder(Color.ink, lineWidth: 2.5))
    }
}

struct ServicesEnd: View {
    let services: [String]

    var body: some View {
        ZStack(alignment: .topLeading) {
            Lettering(text: "Hire me for", size: 27, width: 236)
                .foregroundStyle(.white)
                .at(70, 16)

            VStack(alignment: .leading, spacing: 9) {
                ForEach(services.prefix(4), id: \.self) { service in
                    Text(verbatim: service)
                        .font(.bold(21))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
            .frame(width: 236, alignment: .leading)
            .foregroundStyle(Color(hex: 0xFFE9B8))
            .at(70, 62)
        }
    }
}
