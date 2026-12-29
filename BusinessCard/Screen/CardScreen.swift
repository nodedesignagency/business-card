import SwiftUI

/// The whole app: one business card, hanging from the top of the phone.
struct CardScreen: View {
    let profile: Profile

    @State private var lanyard = Lanyard()
    @State private var prints: Prints
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var wasAway = false

    init(profile: Profile) {
        self.profile = profile
        _prints = State(initialValue: Prints(profile))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Wall()

            // Behind the card, so the card swings in front of it.
            ShareCardButton(profile: profile)
                .padding(.bottom, 14)

            hangingCard
                .ignoresSafeArea()
        }
        .preferredColorScheme(.light)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: lanyard.turnCount)
        .onChange(of: reduceMotion, initial: true) { lanyard.reduceMotion = reduceMotion }
        .onChange(of: scenePhase) {
            switch scenePhase {
            case .background:
                wasAway = true
            case .active where wasAway:
                wasAway = false
                lanyard.greet()
            default:
                break
            }
        }
        .onAppear { lanyard.followGravity() }
        .onDisappear { lanyard.stopFollowingGravity() }
    }

    private var hangingCard: some View {
        GeometryReader { proxy in
            TimelineView(.animation(paused: scenePhase == .background)) { context in
                let rig = lanyard.rig(at: context.date, in: proxy.size)
                ZStack(alignment: .topLeading) {
                    CardShadow(rig: rig)
                    HangingCard(rig: rig, profile: profile, prints: prints, lanyard: lanyard)
                    Strap(rig: rig, name: profile.fullName)
                }
            }
            .coordinateSpace(.named(HangingCard.space))
        }
    }
}

/// Sends the web address of the card through the share sheet.
private struct ShareCardButton: View {
    let profile: Profile

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasArrived = false

    var body: some View {
        ShareLink(
            item: profile.cardLink,
            subject: Text(verbatim: profile.fullName),
            message: Text(verbatim: "\(profile.fullName), \(profile.roleLabel)"),
            preview: SharePreview(profile.fullName, image: Image("Portrait"))
        ) {
            HStack(spacing: 10) {
                Image(systemName: "link")
                    .font(.system(size: 16, weight: .bold))
                Text("Share card by link")
                    .font(.custom("HostGrotesk-Bold", size: 17, relativeTo: .body))
            }
            .foregroundStyle(Color.stock)
            .padding(.horizontal, 26)
            .frame(minHeight: 54)
            .background(Color.ink, in: .capsule)
            .shadow(color: Color(hex: 0x0B1A3A).opacity(0.3), radius: 12, x: -4, y: 9)
        }
        .buttonStyle(PressedButtonStyle())
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        // Waits for the card to open first.
        .opacity(hasArrived ? 1 : 0)
        .offset(y: hasArrived || reduceMotion ? 0 : 24)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.9).delay(1.35)) { hasArrived = true }
        }
    }
}

/// Gives under the finger the moment it lands.
private struct PressedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

/// Artwork worked out once, when the screen is made.
struct Prints {
    let photo: UIImage?
    let plate: UIImage?
    let code: QRCode?

    @MainActor
    init(_ profile: Profile) {
        photo = UIImage(named: "Portrait")
        plate = Halftone.plate(from: photo)
        code = QRCode(profile.vCard)
    }
}

private struct HangingCard: View {
    static let space = "wall"

    let rig: Rig
    let profile: Profile
    let prints: Prints
    let lanyard: Lanyard

    @GestureState private var isTouching = false

    /// How the light catches the card: turning, swinging and tipping all count.
    private var glint: Double {
        sin(rig.yaw) * 1.1 * (isFrontVisible ? 1 : -1) + rig.lean * 1.7 + rig.pitch * 1.2
    }

    private var isFrontVisible: Bool { cos(rig.yaw) > 0 }

    var body: some View {
        ZStack {
            side(turnedBy: rig.yaw, shine: 1) {
                CardFront(profile: profile, photo: prints.photo, plate: prints.plate)
                Hologram(initials: profile.initials, angle: glint * 1.4)
                    .frame(width: 74, height: 74)
                    .offset(x: 210, y: 386)
            }
            .opacity(isFrontVisible ? 1 : 0)
            .allowsHitTesting(isFrontVisible)
            .accessibilityHidden(lanyard.isShowingBack)

            side(turnedBy: rig.yaw - .pi, shine: 0.45) {
                CardBack(profile: profile, code: prints.code)
                    .disabled(lanyard.isDragging)
            }
            .opacity(isFrontVisible ? 0 : 1)
            .allowsHitTesting(!isFrontVisible)
            .accessibilityHidden(!lanyard.isShowingBack)
        }
        .frame(width: Rig.cardSize.width, height: Rig.cardSize.height)
        .contentShape(.rect(cornerRadius: 22))
        .gesture(tapToTurn)
        .simultaneousGesture(drag)
        .onChange(of: isTouching) {
            // The system can take a touch away mid-drag, in which case onEnded never runs.
            if !isTouching { lanyard.release(speed: 0) }
        }
        .modifier(CardPlacement(rig: rig))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card")
        .accessibilityAction(named: "Turn over") { lanyard.turn(by: 1) }
    }

    private func side(turnedBy yaw: Double, shine: Double, @ViewBuilder content: () -> some View) -> some View {
        ZStack(alignment: .topLeading) {
            content()
            Slot()
                .offset(x: 123, y: 20)
            Finish(glint: glint, strength: shine)
        }
        .frame(width: Rig.cardSize.width, height: Rig.cardSize.height, alignment: .topLeading)
        .clipShape(.rect(cornerRadius: 22))
        .modifier(CardTurn(rig: rig, yaw: yaw))
    }

    /// Holding is for swinging the card about, so letting go of a hold doesn't turn it.
    private var tapToTurn: some Gesture {
        LongPressGesture(minimumDuration: 0.35)
            .exclusively(before: TapGesture())
            .onEnded { result in
                if case .second = result, !lanyard.isDragging { lanyard.turn(by: 1) }
            }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
            .updating($isTouching) { _, isTouching, _ in isTouching = true }
            .onChanged { lanyard.touch($0) }
            .onEnded { lanyard.release(speed: $0.velocity.width) }
    }
}

/// Puts the card on the end of the strap.
private struct CardPlacement: ViewModifier {
    let rig: Rig

    func body(content: Content) -> some View {
        let anchor = UnitPoint(x: Rig.slot.x / Rig.cardSize.width, y: Rig.slot.y / Rig.cardSize.height)
        content
            .scaleEffect(rig.scale, anchor: anchor)
            .rotationEffect(.radians(rig.lean), anchor: anchor)
            .offset(x: rig.hook.x - Rig.slot.x, y: rig.hook.y - Rig.slot.y)
    }
}

/// Turns the card around the strap, in perspective.
private struct CardTurn: ViewModifier {
    let rig: Rig
    let yaw: Double

    func body(content: Content) -> some View {
        let anchor = UnitPoint(x: Rig.slot.x / Rig.cardSize.width, y: Rig.slot.y / Rig.cardSize.height)
        content
            .rotation3DEffect(.radians(yaw), axis: (x: 0, y: 1, z: 0), anchor: anchor, perspective: 0.43)
            .rotation3DEffect(.radians(rig.pitch), axis: (x: 1, y: 0, z: 0), anchor: anchor, perspective: 0.43)
    }
}

/// The hole the strap goes through, with the wall showing behind it.
private struct Slot: View {
    var body: some View {
        Capsule()
            .fill(Color(hex: 0x4B6C91).shadow(.inner(color: Color(hex: 0x0A1533).opacity(0.75), radius: 1.5, y: 2)))
            .frame(width: 54, height: 13)
            .shadow(color: .white.opacity(0.6), radius: 0, y: 1)
    }
}

/// Paper grain, a satin laminate that catches the light, and the cut edge of the card.
private struct Finish: View {
    let glint: Double
    let strength: Double

    var body: some View {
        ZStack {
            Image("Grain")
                .resizable(resizingMode: .tile)
                .blendMode(.overlay)
                .opacity(0.5)

            band([(0, 0), (0.417, 0.69), (0.567, 1), (0.65, 0.56), (1, 0)], from: 0.5, to: 1.1)
                .blendMode(.softLight)
                .opacity(strength)

            band([(0, 0), (0.27, 0.24), (0.54, 0.17), (0.59, 0), (0.82, 0), (0.86, 0.14), (1, 0)], from: 0.75, to: 0.97)
                .opacity(strength)

            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0.85), location: 0),
                            .init(color: .white.opacity(0.25), location: 0.12),
                            .init(color: .ink.opacity(0.1), location: 0.85),
                            .init(color: .ink.opacity(0.35), location: 1),
                        ],
                        startPoint: .top, endPoint: .bottom
                    ),
                    lineWidth: 1
                )
        }
        .clipShape(.rect(cornerRadius: 22))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// A diagonal streak. `from` and `to` are distances across the card, and the glint slides it along.
    private func band(_ stops: [(Double, Double)], from: Double, to: Double) -> some View {
        func point(_ distance: Double) -> UnitPoint {
            let along = distance + glint * 0.95
            return UnitPoint(x: -0.205 + along * 1.41, y: 0.32 + along * 0.36)
        }
        return LinearGradient(
            stops: stops.map { .init(color: .white.opacity($0.1), location: $0.0) },
            startPoint: point(from), endPoint: point(to)
        )
    }
}

/// The card's shadow on the wall behind it, thrown down and to the left by the window.
private struct CardShadow: View {
    let rig: Rig

    /// How far the card is reaching out from the wall. Its shadow drops lower, softer and fainter.
    private var reach: Double { max(0, sin(rig.pitch)) }

    var body: some View {
        RoundedRectangle(cornerRadius: 24)
            .fill(Color(hex: 0x0B1A3A).opacity(0.42 - reach * 0.2))
            .frame(width: Rig.cardSize.width, height: Rig.cardSize.height)
            .modifier(CardTurn(rig: rig, yaw: rig.yaw))
            .modifier(CardPlacement(rig: rig))
            .blur(radius: 20 + reach * 26)
            .offset(x: -16 * rig.scale, y: (26 + reach * 90) * rig.scale)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

#Preview {
    CardScreen(profile: .mine)
}
