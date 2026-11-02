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

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { Text("Calculate").navigationTitle("Buy or Pass") }
                .tabItem { Label("Calculate", systemImage: "dollarsign.circle") }
            NavigationStack { Text("Saved").navigationTitle("Saved") }
                .tabItem { Label("Saved", systemImage: "list.bullet") }
            NavigationStack { Text("Settings").navigationTitle("Settings") }
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}
