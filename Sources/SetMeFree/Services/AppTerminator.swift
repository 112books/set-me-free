import AppKit

/// Quits apps the polite way only (same as Cmd+Q). Never force-terminates.
@MainActor
enum AppTerminator {
    /// Returns true if the user confirmed and a quit request was sent.
    @discardableResult
    static func confirmAndQuit(pid: pid_t) -> Bool {
        guard let app = NSRunningApplication(processIdentifier: pid),
              app.activationPolicy == .regular,
              app.processIdentifier != getpid() else { return false }

        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Tancar \(app.localizedName ?? "l'app")?"
        alert.informativeText = "Es tancarà com amb Cmd+Q. Si hi ha canvis sense desar, l'app te'ls demanarà."
        alert.addButton(withTitle: "Tanca")
        alert.addButton(withTitle: "Cancel·la")
        if let icon = app.icon { alert.icon = icon }
        guard alert.runModal() == .alertFirstButtonReturn else { return false }
        return app.terminate() // NEVER forceTerminate()
    }
}
