import SwiftUI
import SwiftData

@main
struct AlYaDaGecApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: SavedItem.self)
    }
}
