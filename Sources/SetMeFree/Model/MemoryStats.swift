import Foundation

enum Pressure: Int32, Sendable {
    case normal = 1
    case warning = 2
    case critical = 4

    var label: String {
        switch self {
        case .normal: "Normal"
        case .warning: "Avís"
        case .critical: "Crítica"
        }
    }
}

/// All values in bytes.
struct MemoryStats: Sendable, Equatable {
    var total: UInt64
    var free: UInt64
    var appMemory: UInt64
    var wired: UInt64
    var compressed: UInt64
    var cached: UInt64
    var swapUsed: UInt64
    var pressure: Pressure

    /// Matches Activity Monitor's "Memory Used".
    var used: UInt64 { appMemory + wired + compressed }

    var usedFraction: Double {
        total == 0 ? 0 : min(1, Double(used) / Double(total))
    }
}
