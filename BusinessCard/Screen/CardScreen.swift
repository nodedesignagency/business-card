import SwiftUI

/// The whole app: a hand of four cards you can throw, turn, and hand across the table.
struct CardScreen: View {
    let profile: Profile

    @State private var deck = Deck()
    @State private var tilt = Tilt()
    @State private var code: QRCode?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let palette = deck.front.suit.palette

        VStack(spacing: 0) {
            Header(profile: profile, deck: deck, tilt: tilt)
                .padding(.horizontal, 24)
                .padding(.top, 8)

            DeckStage(profile: profile, code: code, deck: deck, tilt: tilt)

            SuitTabs(deck: deck)
                .opacity(deck.isHandedOver ? 0 : 1)
                .disabled(deck.isHandedOver)
                .padding(.bottom, 12)

            Button {
                deck.setHandedOver(!deck.isHandedOver)
            } label: {
                Text(deck.isHandedOver ? "Take it back" : "Hand it over")
                    .font(.custom("DelaGothicOne-Regular", size: 19, relativeTo: .headline))
                    .foregroundStyle(Color.ink)
                    .contentTransition(.opacity)
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .background(palette.stock, in: .capsule)
            }
            .buttonStyle(PressedButtonStyle())
            .accessibilityIdentifier("hand-over")
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .background { Table(suit: deck.front.suit, tilt: tilt) }
        .preferredColorScheme(.dark)
        .sensoryFeedback(.impact(weight: .light), trigger: deck.throwCount)
        .sensoryFeedback(.impact(flexibility: .rigid), trigger: deck.turnCount)
        .sensoryFeedback(.impact(weight: .medium), trigger: deck.isHandedOver)
        .onChange(of: reduceMotion, initial: true) { deck.reduceMotion = reduceMotion }
        .task {
            code = QRCode(profile.vCard)
            await deck.deal()
        }
        .task { await tilt.follow() }
    }
}

private struct Header: View {
    let profile: Profile
    let deck: Deck
    let tilt: Tilt

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: profile.fullName)
                    .font(.custom("DelaGothicOne-Regular", size: 24, relativeTo: .title2))
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: subtitle)
                    .font(.custom("FamiljenGrotesk-Medium", size: 18, relativeTo: .body))
                    .contentTransition(.opacity)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)

            ShareLink(
                item: ContactFile(profile),
                preview: SharePreview(profile.fullName, image: Image("night-head"))
            ) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(Color.ink)
                    .frame(width: 48, height: 48)
                    .background(deck.front.suit.palette.stock, in: .circle)
            }
            .buttonStyle(PressedButtonStyle())
            .accessibilityLabel("Share contact")
        }
    }

    private var subtitle: String {
        guard deck.isHandedOver else { return profile.role }
        if (tilt.reader == .them) != deck.isTurnedToThem { return "Facing the person across from you" }
        return tilt.isAvailable ? "Lay the phone flat to face them" : "Tap the card to face them"
    }
}

/// One pip per card. Tapping one riffles through to it.
private struct SuitTabs: View {
    let deck: Deck

    var body: some View {
        HStack(spacing: 10) {
            ForEach(Suit.allCases) { suit in
                let isFront = deck.front.suit == suit
                Button {
                    Task { await deck.bring(suit) }
                } label: {
                    Pip(suit: suit)
                        .fill(deck.front.suit.palette.stock)
                        .frame(width: 22, height: 22)
                        .scaleEffect(isFront ? 1.3 : 0.9)
                        .opacity(isFront ? 1 : 0.5)
                        .frame(width: 48, height: 48)
                        .contentShape(.rect)
                }
                .buttonStyle(PressedButtonStyle())
                .accessibilityLabel(suit.title)
                .accessibilityAddTraits(isFront ? .isSelected : [])
            }
        }
    }
}

/// The table takes the colour of whichever suit is on top.
private struct Table: View {
    let suit: Suit
    let tilt: Tilt

    var body: some View {
        ZStack {
            suit.palette.table
            Pip(suit: suit)
                .fill(.black.opacity(0.1))
                .frame(width: 620, height: 620)
                .offset(x: -tilt.lean.width * 18, y: tilt.lean.height * 18)
                .id(suit)
                .transition(.scale(scale: 0.7).combined(with: .opacity))
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

#Preview {
    CardScreen(profile: .mine)
}
