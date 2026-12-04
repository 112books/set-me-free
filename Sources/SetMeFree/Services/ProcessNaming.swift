import Darwin
import Foundation

/// Helpers to give interpreter processes (node, python…) a meaningful name and to
/// attribute XPC helpers (e.g. WebKit web content) to the app that owns them.
enum ProcessNaming {
    static let interpreters: Set<String> = ["node", "python", "python3", "ruby", "bun", "deno", "java", "perl", "php"]

    /// Command-line arguments of a process we own (KERN_PROCARGS2). Empty if not allowed.
    static func arguments(of pid: pid_t) -> [String] {
        var mib: [Int32] = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0, size > 0 else { return [] }
        var buf = [UInt8](repeating: 0, count: size)
        guard sysctl(&mib, 3, &buf, &size, nil, 0) == 0, size > MemoryLayout<Int32>.size else { return [] }

        let argc = buf.withUnsafeBytes { $0.load(as: Int32.self) }
        var i = MemoryLayout<Int32>.size
        // Skip executable path, then the NUL padding.
        while i < size, buf[i] != 0 { i += 1 }
        while i < size, buf[i] == 0 { i += 1 }

        var args: [String] = []
        while i < size, args.count < argc {
            let start = i
            while i < size, buf[i] != 0 { i += 1 }
            args.append(String(decoding: buf[start..<i], as: UTF8.self))
            i += 1
        }
        return args
    }

    /// "node · @deepseek-ai/dsh", "python3 · server.py"… or nil if nothing better is known.
    static func friendlyName(interpreter: String, pid: pid_t) -> String? {
        let args = arguments(of: pid)
        guard let script = args.dropFirst().first(where: { !$0.hasPrefix("-") }) else { return nil }
        if let r = script.range(of: "node_modules/", options: .backwards) {
            let parts = script[r.upperBound...].split(separator: "/")
            guard let first = parts.first else { return nil }
            let pkg = first.hasPrefix("@") && parts.count > 1 ? "\(first)/\(parts[1])" : String(first)
            return "\(interpreter) · \(pkg)"
        }
        return "\(interpreter) · \((script as NSString).lastPathComponent)"
    }

    /// Some tools install their binary as ".../claude/versions/2.1.336": use "claude".
    static func nameFromPath(_ path: String, fallback: String) -> String {
        let isVersion = { (c: String) in !c.isEmpty && c.allSatisfy { $0.isNumber || $0 == "." } }
        guard isVersion(fallback) else { return fallback }
        let skip: Set<String> = ["versions", "bin", "libexec", "current"]
        for c in path.split(separator: "/").reversed().map(String.init) where !isVersion(c) && !skip.contains(c) {
            return c
        }
        return fallback
    }

    // MARK: Responsible process (private but stable libsystem symbol, looked up dynamically)

    private typealias ResponsibleFn = @convention(c) (pid_t) -> pid_t
    private static let responsibleFn: ResponsibleFn? = {
        guard let sym = dlsym(UnsafeMutableRawPointer(bitPattern: -2), // RTLD_DEFAULT
                              "responsibility_get_pid_responsible_for_pid") else { return nil }
        return unsafeBitCast(sym, to: ResponsibleFn.self)
    }()

    /// PID of the process responsible for `pid` (e.g. Safari for a WebContent process).
    static func responsiblePID(for pid: pid_t) -> pid_t? {
        guard let fn = responsibleFn else { return nil }
        let r = fn(pid)
        return r > 0 && r != pid ? r : nil
    }

    /// Only XPC helpers are re-attributed; CLI tools stay separate (a terminal is
    /// "responsible" for everything run inside it, which would hide them).
    static func isXPCHelper(path: String) -> Bool {
        path.contains(".xpc/")
    }
}
