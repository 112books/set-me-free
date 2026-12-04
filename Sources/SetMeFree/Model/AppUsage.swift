import AppKit

struct AppUsage: Identifiable, Sendable {
    /// Group key: the outermost ".app" path, or the process name.
    let id: String
    var name: String
    var bytes: UInt64
    /// PID of the main app process, when it is a regular running app.
    var mainPID: pid_t?
    var closable: Bool
}
