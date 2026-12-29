import Foundation

/// Everything printed on the cards. Edit `Profile.mine` to make this yours.
struct Profile: Equatable, Sendable {
    struct Skill: Equatable, Sendable {
        /// 2 to 10, like the number on a playing card.
        var rank: Int
        var name: String
    }

    struct Social: Equatable, Sendable {
        var name: String
        var handle: String
        var url: URL
    }

    var firstName: String
    var lastName: String
    var role: String

    var email: String
    /// Digits as they should be dialled, with the country code.
    var phone: String
    /// The same number, spaced for reading.
    var phoneLabel: String
    var website: URL

    var city: String
    var timeZone: TimeZone

    var skills: [Skill]
    var services: [String]
    var houseRules: [String]
    var socials: [Social]

    var fullName: String { "\(firstName) \(lastName)" }
    var initial: String { String(firstName.prefix(1)).uppercased() }
    var websiteLabel: String { website.host() ?? website.absoluteString }
}

extension Profile {
    /// Sample details. Four skills, up to four services and three of everything else fit best.
    static let mine = Profile(
        firstName: "Remi",
        lastName: "Vale",
        role: "Brand and motion designer",
        email: "hello@example.com",
        phone: "+15550100142",
        phoneLabel: "+1 555 010 0142",
        website: URL(string: "https://example.com")!,
        city: "Lisbon",
        timeZone: TimeZone(identifier: "Europe/Lisbon") ?? .current,
        skills: [
            Skill(rank: 9, name: "Type"),
            Skill(rank: 10, name: "Colour"),
            Skill(rank: 8, name: "Motion"),
            Skill(rank: 7, name: "Code"),
        ],
        services: ["Brand identity", "Title sequences", "Packaging", "Launch films"],
        houseRules: [
            "I answer within a day.",
            "No calls before ten.",
            "One round of notes beats five.",
        ],
        socials: [
            Social(name: "Instagram", handle: "@remivale", url: URL(string: "https://example.com/instagram")!),
            Social(name: "Are.na", handle: "remi-vale", url: URL(string: "https://example.com/arena")!),
            Social(name: "LinkedIn", handle: "in/remivale", url: URL(string: "https://example.com/linkedin")!),
        ]
    )
}

extension Profile {
    /// The contact as a vCard 3.0, used by both the QR code and the share sheet.
    var vCard: String {
        let lines = [
            "BEGIN:VCARD",
            "VERSION:3.0",
            "N:\(Self.escaped(lastName));\(Self.escaped(firstName));;;",
            "FN:\(Self.escaped(fullName))",
            "TITLE:\(Self.escaped(role))",
            "EMAIL;TYPE=INTERNET:\(email)",
            "TEL;TYPE=CELL:\(phone)",
            "URL:\(website.absoluteString)",
            "END:VCARD",
        ]
        return lines.map { $0 + "\r\n" }.joined()
    }

    private static func escaped(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: ",", with: "\\,")
            .replacingOccurrences(of: ";", with: "\\;")
            .replacingOccurrences(of: "\n", with: "\\n")
    }
}
