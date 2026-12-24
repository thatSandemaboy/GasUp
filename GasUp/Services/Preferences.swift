import Foundation
import ServiceManagement

/// Settings that survive a relaunch.
@MainActor
final class Preferences {
    private enum Key {
        static let popupInterval = "popupIntervalMinutes"
        static let pausedUntil = "pausedUntil"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var popupInterval: PopupInterval {
        get {
            PopupInterval(rawValue: defaults.integer(forKey: Key.popupInterval)) ?? .standard
        }
        set {
            defaults.set(newValue.rawValue, forKey: Key.popupInterval)
        }
    }

    /// Scheduled maxims are held back until this moment. Nil when not paused.
    var pausedUntil: Date? {
        get {
            defaults.object(forKey: Key.pausedUntil) as? Date
        }
        set {
            if let newValue {
                defaults.set(newValue, forKey: Key.pausedUntil)
            } else {
                defaults.removeObject(forKey: Key.pausedUntil)
            }
        }
    }

    var isPaused: Bool {
        PauseState.isPaused(until: pausedUntil, now: Date())
    }

    var launchesAtLogin: Bool {
        SMAppService.mainApp.status == .enabled
    }

    func setLaunchesAtLogin(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
