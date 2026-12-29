import SwiftUI

/// The front of a card. Like a court card it is double-ended: the lower half is upside down
/// for you, and the right way up for the person across the table.
struct CardFace: View {
    let suit: Suit
    let profile: Profile
    let isTurned: Bool
    let gaze: Gaze
    let canTap: () -> Bool

    static let endSize = CGSize(width: 316, height: 226)

    var body: some View {
        let palette = suit.palette

        ZStack {
            VStack(spacing: 0) {
                end(palette.yourEnd, isUpright: !isTurned) { yourEnd }
                end(palette.theirEnd, isUpright: isTurned) { theirEnd }
                    .rotationEffect(.degrees(180))
            }
            .clipShape(.rect(cornerRadius: 16))

            CornerIndex(suit: suit, initial: profile.initial)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            CornerIndex(suit: suit, initial: profile.initial)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .rotationEffect(.degrees(180))
        }
        .frame(width: Fan.cardSize.width, height: Fan.cardSize.height)
        .background(palette.stock)
        .clipShape(.rect(cornerRadius: CardShape.radius))
        .overlay(CardShape.outline)
    }

    /// Links only work on the end facing you. A tap on the other end turns the card instead.
    private func end(_ color: Color, isUpright: Bool, @ViewBuilder content: () -> some View) -> some View {
        ZStack(alignment: .topLeading) {
            color
            content()
        }
        .frame(width: Self.endSize.width, height: Self.endSize.height, alignment: .topLeading)
        .clipped()
        .allowsHitTesting(isUpright)
    }

    @ViewBuilder private var yourEnd: some View {
        switch suit {
        case .hearts: PortraitEnd(name: profile.firstName, mood: .day, isAwake: !isTurned, gaze: gaze)
        case .diamonds: SkillsEnd(skills: profile.skills)
        case .clubs: ClockEnd(city: profile.city, timeZone: profile.timeZone)
        case .spades: ContactEnd(profile: profile, canTap: canTap)
        }
    }

    @ViewBuilder private var theirEnd: some View {
        switch suit {
        case .hearts: PortraitEnd(name: profile.firstName, mood: .night, isAwake: isTurned, gaze: gaze.reversed)
        case .diamonds: ServicesEnd(services: profile.services)
        case .clubs: HouseRulesEnd(rules: profile.houseRules)
        case .spades: SocialsEnd(socials: profile.socials, canTap: canTap)
        }
    }
}

enum CardShape {
    static let radius: CGFloat = 26

    static var outline: some View {
        RoundedRectangle(cornerRadius: radius).strokeBorder(Color.ink, lineWidth: 2.5)
    }
}

/// The initial and pip in the corner, cut out of the artwork in the colour of the card.
private struct CornerIndex: View {
    let suit: Suit
    let initial: String

    var body: some View {
        VStack(spacing: 4) {
            Lettering(text: initial, size: 34)
            Pip(suit: suit)
                .frame(width: 26, height: 26)
        }
        .foregroundStyle(suit.palette.pip)
        .frame(width: 56, height: 82)
        .padding(.leading, 10)
        .padding(.top, 12)
        .padding(.trailing, 2)
        .padding(.bottom, 4)
        .background(suit.palette.stock, in: UnevenRoundedRectangle(bottomTrailingRadius: 16))
    }
}
