import Foundation
import ServiceManagement
import UserNotifications

/// Launch-at-login (SMAppService) and pressure notifications.
@MainActor
enum Preferences {
    private static let notifyKey = "notifyOnPressure"

    /// Notifications and login items need a real .app bundle (not `swift run`).
    static var isBundled: Bool { Bundle.main.bundleURL.pathExtension == "app" }

    static var launchAtLogin: Bool {
        get { isBundled && SMAppService.mainApp.status == .enabled }
        set {
            guard isBundled else { return }
            do {
                if newValue { try SMAppService.mainApp.register() }
                else { try SMAppService.mainApp.unregister() }
            } catch {
                NSLog("SetMeFree: launch at login failed: \(error)")
            }
        }
    }

    static var notifyOnPressure: Bool {
        get { UserDefaults.standard.object(forKey: notifyKey) as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: notifyKey)
            if newValue { requestNotificationPermission() }
        }
    }

    static func requestNotificationPermission() {
        guard isBundled else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func notify(title: String, body: String) {
        guard isBundled else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let req = UNNotificationRequest(identifier: "pressure", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }
}
