import SwiftUI

extension Pressure {
    var color: Color {
        switch self {
        case .normal: .green
        case .warning: .orange
        case .critical: .red
        }
    }
}

struct PressureBadge: View {
    let pressure: Pressure
    var body: some View {
        HStack(spacing: 6) {
            Text("Pressió:")
            Circle().fill(pressure.color).frame(width: 10, height: 10)
            Text(pressure.label).fontWeight(.semibold)
        }
    }
}
