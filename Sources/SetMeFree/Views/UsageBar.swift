import SwiftUI

struct UsageBar: View {
    let stats: MemoryStats
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                ProgressView(value: stats.usedFraction)
                    .tint(stats.pressure.color)
                Text("\(Format.gbNumber(stats.used)) / \(Format.gb(stats.total))")
                    .monospacedDigit()
                    .font(.callout)
            }
            Text("App \(Format.gbNumber(stats.appMemory)) · Wired \(Format.gbNumber(stats.wired)) · Compr. \(Format.gbNumber(stats.compressed))")
                .font(.caption).foregroundStyle(.secondary)
            Text("Cau \(Format.gb(stats.cached)) · Swap \(Format.gb(stats.swapUsed)) · Lliure \(Format.gb(stats.free))")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}
