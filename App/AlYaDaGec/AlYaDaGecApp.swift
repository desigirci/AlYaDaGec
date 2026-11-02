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
    @State private var settings: SettingsModel
    @State private var calculator: CalculateViewModel

    init() {
        let settings = SettingsModel()
        _settings = State(initialValue: settings)
        _calculator = State(initialValue: CalculateViewModel(settings: settings))
    }

    var body: some View {
        TabView {
            NavigationStack { CalculateView(vm: calculator).navigationTitle("Buy or Pass") }
                .tabItem { Label("Calculate", systemImage: "dollarsign.circle") }
            NavigationStack { Text("Saved").navigationTitle("Saved") }
                .tabItem { Label("Saved", systemImage: "list.bullet") }
            NavigationStack { Text("Settings").navigationTitle("Settings") }
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}
