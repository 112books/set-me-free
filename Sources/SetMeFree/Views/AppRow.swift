import SwiftUI
import AppKit

struct AppRow: View {
    let app: AppUsage
    let isQuitting: Bool
    let onQuit: () -> Void

    private var icon: NSImage? {
        if let pid = app.mainPID, let img = NSRunningApplication(processIdentifier: pid)?.icon {
            return img
        }
        if app.id.hasSuffix(".app") { return NSWorkspace.shared.icon(forFile: app.id) }
        return nil
    }

    var body: some View {
        HStack(spacing: 8) {
            Group {
                if let icon { Image(nsImage: icon).resizable() }
                else { Image(systemName: "gearshape").foregroundStyle(.secondary) }
            }
            .frame(width: 16, height: 16)

            Text(app.name).lineLimit(1).truncationMode(.middle)
            Spacer()
            if isQuitting {
                Text("Esperant que es tanqui…").font(.caption).foregroundStyle(.secondary)
            } else {
                Text(Format.gb(app.bytes)).monospacedDigit().foregroundStyle(.secondary)
            }
            if app.closable && !isQuitting {
                Button(action: onQuit) {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.borderless)
                .help("Tanca \(app.name) (com Cmd+Q)")
            } else {
                Color.clear.frame(width: 16, height: 16)
            }
        }
        .font(.callout)
    }
}
