import SwiftUI

@main
struct BusinessCardApp: App {
    var body: some Scene {
        WindowGroup {
            CardScreen(profile: .mine)
        }
    }
}
