import SwiftUI

/// The native macOS entry point for the BetterGI companion app.
@main
struct BetterGICompanionApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 620, minHeight: 680)
        }
    }
}
