import Foundation

enum PurgeOutcome: Sendable {
    case success
    case cancelled
    case failed(String)
}

enum Purger {
    /// Runs /usr/sbin/purge. Tries passwordless sudo first (only works if the user
    /// installed the optional sudoers rule), then falls back to the admin prompt.
    /// Blocking: call from a background task.
    static func purge() -> PurgeOutcome {
        if run("/usr/bin/sudo", ["-n", "/usr/sbin/purge"]).status == 0 {
            return .success
        }
        let r = run("/usr/bin/osascript",
                    ["-e", "do shell script \"/usr/sbin/purge\" with administrator privileges"])
        if r.status == 0 { return .success }
        // osascript error -128 = user cancelled
        if r.stderr.contains("-128") { return .cancelled }
        return .failed(r.stderr.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private static func run(_ exe: String, _ args: [String]) -> (status: Int32, stderr: String) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: exe)
        p.arguments = args
        let err = Pipe()
        p.standardError = err
        p.standardOutput = FileHandle.nullDevice
        do { try p.run() } catch { return (-1, error.localizedDescription) }
        p.waitUntilExit()
        let data = err.fileHandleForReading.readDataToEndOfFile()
        return (p.terminationStatus, String(decoding: data, as: UTF8.self))
    }
}
