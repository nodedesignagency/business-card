import SwiftUI

struct CardFront: View {
    let profile: Profile
    let photo: UIImage?
    let plate: UIImage?

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.stock

            Lettering(text: profile.firstName.uppercased())
                .fill(Color.red)
                .frame(width: 268, height: 160)
                .offset(x: 16, y: 50)

            portrait

            Lettering(text: profile.lastName.uppercased(), alignment: .bottomLeading)
                .fill(Color.stock)
                .frame(width: 180, height: 88)
                .offset(x: 16, y: 372)

            caption(profile.role, alignment: .leading)
                .offset(x: 17, y: 236)
            caption(profile.place, alignment: .trailing)
                .frame(width: 283, alignment: .trailing)
                .offset(y: 236)
        }
        .accessibilityElement()
        .accessibilityLabel("\(profile.fullName), \(profile.roleLabel), \(profile.placeLabel)")
    }

    /// The silhouette knocks the lettering out behind it, then the ink goes on top.
    @ViewBuilder private var portrait: some View {
        ZStack(alignment: .top) {
            if let photo {
                Image(uiImage: photo.withRenderingMode(.alwaysTemplate))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .foregroundStyle(Color.stock)
            }
            if let plate {
                Image(uiImage: plate)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .foregroundStyle(Color.ink)
            }
        }
        .frame(width: 324)
        .offset(x: -12, y: 118)
    }

    private func caption(_ lines: [String], alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            ForEach(lines, id: \.self) { line in
                Text(verbatim: line).frame(height: 16)
            }
        }
        .font(.label(13))
        .foregroundStyle(Color.ink)
        .fixedSize()
    }
}
