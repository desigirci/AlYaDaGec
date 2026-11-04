import SwiftUI
import SwiftData
import AlYaDaGecCore

struct RootView: View {
    @Environment(\.modelContext) private var context
    @State private var settings: SettingsModel
    @State private var calculator: CalculateViewModel
    @State private var pro = ProStore()
    private var isPro: Bool { pro.isPro }
    @State private var showScanner = false
    @State private var showPaywall = false
    @State private var toast: String?

    init() {
        let settings = SettingsModel()
        _settings = State(initialValue: settings)
        _calculator = State(initialValue: CalculateViewModel(settings: settings))
    }

    var body: some View {
        TabView {
            NavigationStack {
                CalculateView(vm: calculator,
                              onScan: BarcodeScannerView.isAvailable ? { showScanner = true } : nil,
                              onSave: save)
                    .navigationTitle("Buy or Pass")
            }
            .tabItem { Label("Calculate", systemImage: "dollarsign.circle") }

            NavigationStack {
                SavedListView(isPro: isPro, onNeedPro: { showPaywall = true })
                    .navigationTitle("Saved")
            }
            .tabItem { Label("Saved", systemImage: "list.bullet") }

            NavigationStack {
                SettingsView(model: settings, isPro: isPro, onNeedPro: { showPaywall = true })
                    .navigationTitle("Settings")
            }
            .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .sheet(isPresented: $showScanner) {
            ScannerSheet { code in
                calculator.barcode = code
                Task { await calculator.lookUp() }
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView(store: pro)
        }
        .task {
            await pro.refreshEntitlements()
            await pro.loadProducts()
        }
        .overlay(alignment: .top) {
            if let toast {
                Text(toast)
                    .font(.subheadline.bold())
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(.thinMaterial, in: Capsule())
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut, value: toast)
    }

    private func save() {
        do {
            switch try SaveAction.save(from: calculator, isPro: isPro, context: context) {
            case .saved: show("Saved")
            case .needsPro: showPaywall = true
            case .nothingToSave: break
            }
        } catch {
            show("Couldn't save. Please try again.")
        }
    }

    private func show(_ message: String) {
        toast = message
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            if toast == message { toast = nil }
        }
    }
}
