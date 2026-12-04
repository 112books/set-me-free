import SwiftUI

@main
struct SetMeFreeApp: App {
    // SwiftUI macros (@State) are unavailable with Command Line Tools only; keep a single shared instance.
    private let monitor = MemoryMonitor.shared

    init() {
        let args = CommandLine.arguments
        if args.contains("--dump") { Self.dump(); exit(0) }
        // --render-icon <size> <path.png>
        if let i = args.firstIndex(of: "--render-icon"), args.count > i + 2, let size = Double(args[i + 1]) {
            IconArt.writePNG(size: size, to: args[i + 2]); exit(0)
        }
    }

    /// Debug: print readings to stdout to compare with vm_stat / Activity Monitor.
    @MainActor
    static func dump() {
        guard let s = MemoryReader.read() else { print("read failed"); return }
        let mb = { (b: UInt64) in String(format: "%8.0f MB", Double(b) / 1_048_576) }
        print("total     ", mb(s.total))
        print("used      ", mb(s.used))
        print("app       ", mb(s.appMemory))
        print("wired     ", mb(s.wired))
        print("compressed", mb(s.compressed))
        print("cached    ", mb(s.cached))
        print("free      ", mb(s.free))
        print("swap      ", mb(s.swapUsed))
        print("pressure  ", s.pressure.label)
        print("--- top apps ---")
        for a in ProcessReader.topApps(from: ProcessReader.sample()) {
            print(mb(a.bytes), a.closable ? "[x]" : "   ", a.name)
        }
    }

    var body: some Scene {
        MenuBarExtra {
            PanelView(monitor: monitor)
        } label: {
            MenuBarLabel(stats: monitor.stats)
        }
        .menuBarExtraStyle(.window)
    }
}

struct MenuBarLabel: View {
    let stats: MemoryStats?

    var body: some View {
        // Template (follows light/dark) when pressure is normal; tinted orange/red otherwise.
        let tint: NSColor? = switch stats?.pressure {
        case .warning: .systemOrange
        case .critical: .systemRed
        default: nil
        }
        Image(nsImage: IconArt.menuBarImage(tint: tint))
        if let stats {
            Text("\(Int((stats.usedFraction * 100).rounded()))%")
        }
    }
}
