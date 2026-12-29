import CoreTransferable
import UniformTypeIdentifiers

/// The profile as a .vcf file, so AirDrop and Messages offer "Add to Contacts".
struct ContactFile: Transferable, Sendable {
    var name: String
    var vCard: String

    init(_ profile: Profile) {
        name = profile.fullName
        vCard = profile.vCard
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .vCard) { Data($0.vCard.utf8) }
            .suggestedFileName { "\($0.name).vcf" }
    }
}
