import AppKit
import Darwin

/// Raw per-process sample, gathered off the main thread.
struct ProcessSample: Sendable {
    let pid: pid_t
    let path: String
    let name: String
    let footprint: UInt64
    /// For XPC helpers: path of the responsible process (e.g. Safari for WebContent).
    var ownerPath: String?
}

enum ProcessReader {
    /// Reads footprints of all processes we are allowed to inspect (current user's).
    static func sample() -> [ProcessSample] {
        let estimate = proc_listallpids(nil, 0)
        guard estimate > 0 else { return [] }
        var pids = [pid_t](repeating: 0, count: Int(estimate) * 2)
        let count = pids.withUnsafeMutableBytes {
            proc_listallpids($0.baseAddress, Int32($0.count))
        }
        guard count > 0 else { return [] }

        var result: [ProcessSample] = []
        result.reserveCapacity(Int(count))
        var pathBuf = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
        var nameBuf = [CChar](repeating: 0, count: 256)

        for pid in pids.prefix(Int(count)) where pid > 0 {
            guard let fp = footprint(of: pid), fp > 0 else { continue }
            let pathLen = proc_pidpath(pid, &pathBuf, UInt32(pathBuf.count))
            let path = pathLen > 0 ? cString(pathBuf) : ""
            let nameLen = proc_name(pid, &nameBuf, UInt32(nameBuf.count))
            var name = nameLen > 0 ? cString(nameBuf) : (path as NSString).lastPathComponent
            name = ProcessNaming.nameFromPath(path, fallback: name)
            if ProcessNaming.interpreters.contains(name),
               let friendly = ProcessNaming.friendlyName(interpreter: name, pid: pid) {
                name = friendly
            }
            var owner: String?
            if ProcessNaming.isXPCHelper(path: path), let rpid = ProcessNaming.responsiblePID(for: pid) {
                let len = proc_pidpath(rpid, &pathBuf, UInt32(pathBuf.count))
                if len > 0 { owner = cString(pathBuf) }
            }
            result.append(ProcessSample(pid: pid, path: path, name: name, footprint: fp, ownerPath: owner))
        }
        return result
    }

    private static func cString(_ buf: [CChar]) -> String {
        let bytes = buf.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        return String(decoding: bytes, as: UTF8.self)
    }

    private static func footprint(of pid: pid_t) -> UInt64? {
        var info = rusage_info_v4()
        let r = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(pid, RUSAGE_INFO_V4, $0)
            }
        }
        return r == 0 ? info.ri_phys_footprint : nil
    }

    /// Outermost ".app" bundle path in an executable path, if any.
    static func appBundlePath(for path: String) -> String? {
        guard let range = path.range(of: ".app/") else { return nil }
        return String(path[..<range.lowerBound]) + ".app"
    }

    /// Groups samples per app and matches them with running apps. Must run on main actor
    /// because it touches NSWorkspace / NSRunningApplication.
    @MainActor
    static func topApps(from samples: [ProcessSample], limit: Int = 8) -> [AppUsage] {
        let selfID = Bundle.main.bundleIdentifier
        var running: [String: NSRunningApplication] = [:]
        for app in NSWorkspace.shared.runningApplications {
            if let p = app.bundleURL?.standardizedFileURL.path { running[p] = app }
        }

        var groups: [String: AppUsage] = [:]
        for s in samples {
            let key = s.ownerPath.flatMap(appBundlePath(for:)) ?? appBundlePath(for: s.path) ?? s.name
            if var g = groups[key] {
                g.bytes += s.footprint
                groups[key] = g
                continue
            }
            var usage = AppUsage(id: key, name: s.name, bytes: s.footprint, mainPID: nil, closable: false)
            if let app = running[key] {
                usage.name = app.localizedName ?? usage.name
                usage.mainPID = app.processIdentifier
                usage.closable = app.activationPolicy == .regular
                    && app.bundleIdentifier != selfID
                    && app.bundleIdentifier != "com.apple.finder"
                    && app.processIdentifier != getpid()
            } else if key.hasSuffix(".app") {
                usage.name = ((key as NSString).lastPathComponent as NSString).deletingPathExtension
            }
            groups[key] = usage
        }
        return groups.values.sorted { $0.bytes > $1.bytes }.prefix(limit).map { $0 }
    }
}
