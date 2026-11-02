import Foundation
import Observation
import AlYaDaGecCore

/// Holds the user's settings and saves every change.
@MainActor
@Observable
final class SettingsModel {
    @ObservationIgnored private let store: FeeSettingsStore

    var settings: FeeSettings {
        didSet { store.save(settings) }
    }

    init(store: FeeSettingsStore = FeeSettingsStore()) {
        self.store = store
        self.settings = store.load()
    }
}
