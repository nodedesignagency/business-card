import Foundation

/// Everything printed on the card. Edit `Profile.mine` to make it yours, and swap the photo
/// in Assets.xcassets/Portrait for a cut-out of yourself on a transparent background.
struct Profile: Equatable, Sendable {
    var firstName: String
    var lastName: String
    /// Printed to the left of the portrait, one entry per line.
    var role: [String]
    /// Printed to the right of the portrait, one entry per line.
    var place: [String]

    var email: String
    /// Digits as they should be dialled, with the country code.
    var phone: String
    /// The same number, spaced for reading.
    var phoneLabel: String
    var website: URL
    /// Where this card lives online. "Share card by link" sends this address.
    var cardLink: URL

    var fullName: String { "\(firstName) \(lastName)" }
    var initials: String { (firstName.prefix(1) + lastName.prefix(1)).uppercased() }
    var roleLabel: String { role.joined(separator: " ") }
    var placeLabel: String { place.joined(separator: " ") }
    var websiteLabel: String { website.host() ?? website.absoluteString }
}

extension Profile {
    /// Sample details.
    static let mine = Profile(
        firstName: "Remi",
        lastName: "Vale",
        role: ["Brand and", "motion", "designer"],
        place: ["Lisbon,", "Portugal"],
        email: "hello@example.com",
        phone: "+15550100142",
        phoneLabel: "+1 555 010 0142",
        website: URL(string: "https://example.com")!,
        cardLink: URL(string: "https://example.com/card")!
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
            "TITLE:\(Self.escaped(roleLabel))",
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
