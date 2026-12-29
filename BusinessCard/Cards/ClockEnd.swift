import SwiftUI

/// The time where the person works, on a clock that counts hours in clubs.
struct ClockEnd: View {
    let city: String
    let timeZone: TimeZone

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let time = ClockTime(context.date, in: timeZone)

            ZStack(alignment: .topLeading) {
                ClockDial(time: time)
                    .frame(width: 194, height: 194)
                    .at(112, 16)

                VStack(alignment: .leading, spacing: 5) {
                    Text(verbatim: city)
                        .font(.bold(17))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Lettering(text: time.label, size: 26)
                }
                .frame(width: 92, height: 60, alignment: .bottomLeading)
                .foregroundStyle(.white)
                .at(16, 150)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct ClockTime: Equatable {
    var hour: Int
    var minute: Int
    var second: Int

    init(_ date: Date, in timeZone: TimeZone) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        hour = parts.hour ?? 0
        minute = parts.minute ?? 0
        second = parts.second ?? 0
    }

    var label: String { String(format: "%02d:%02d", hour, minute) }
    var hourDegrees: Double { Double(hour % 12) * 30 + Double(minute) * 0.5 }
    var minuteDegrees: Double { Double(minute) * 6 + Double(second) * 0.1 }
    var secondDegrees: Double { Double(second) * 6 }
}

private struct ClockDial: View {
    let time: ClockTime

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(hex: 0xD3F0C4))
                .overlay(Circle().strokeBorder(Color.ink, lineWidth: 4.5))

            ForEach(0..<12) { hour in
                let size: CGFloat = hour.isMultiple(of: 3) ? 25 : 14
                Pip(suit: .clubs)
                    .fill(Color(hex: 0x0A5C36))
                    .frame(width: size, height: size)
                    .offset(y: -72)
                    .rotationEffect(.degrees(Double(hour) * 30))
            }

            hand(length: 42, width: 10).rotationEffect(.degrees(time.hourDegrees))
            hand(length: 60, width: 7).rotationEffect(.degrees(time.minuteDegrees))
            Capsule()
                .fill(Color(hex: 0xE3202E))
                .frame(width: 3, height: 78)
                .offset(y: -25)
                .rotationEffect(.degrees(time.secondDegrees))

            Circle()
                .fill(Color(hex: 0xFFB000))
                .overlay(Circle().strokeBorder(Color.ink, lineWidth: 4))
                .frame(width: 20, height: 20)
        }
        .accessibilityHidden(true)
    }

    private func hand(length: CGFloat, width: CGFloat) -> some View {
        Capsule()
            .fill(Color.ink)
            .frame(width: width, height: length + width)
            .offset(y: -length / 2)
    }
}

struct HouseRulesEnd: View {
    let rules: [String]

    var body: some View {
        ZStack(alignment: .topLeading) {
            Lettering(text: "House rules", size: 27, width: 236)
                .foregroundStyle(Color(hex: 0x0A5C36))
                .at(70, 16)

            VStack(alignment: .leading, spacing: 11) {
                ForEach(rules.prefix(3), id: \.self) { rule in
                    Text(verbatim: rule)
                        .font(.bold(19))
                        .lineSpacing(-1)
                        .minimumScaleFactor(0.7)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(width: 232, alignment: .leading)
            .foregroundStyle(Color.ink)
            .at(70, 64)
        }
    }
}
