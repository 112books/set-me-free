import SwiftUI
import AppKit

struct PanelView: View {
    let monitor: MemoryMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Set Me Free").font(.title3).fontWeight(.bold)
                Text("Allibera'm!").font(.callout).foregroundStyle(.secondary)
                Spacer()
                Text("v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev")")
                    .font(.caption2).foregroundStyle(.tertiary)
            }

            if let stats = monitor.stats {
                PressureBadge(pressure: stats.pressure)
                UsageBar(stats: stats)
            } else {
                Text("No s'ha pogut llegir la memòria").foregroundStyle(.secondary)
            }

            Divider()

            purgeSection

            Divider()

            Text("Qui consumeix més").font(.headline)
            if monitor.topApps.isEmpty {
                ProgressView().controlSize(.small)
            } else {
                ForEach(monitor.topApps) { app in
                    AppRow(app: app,
                           isQuitting: app.mainPID.map { monitor.quitting.contains($0) } ?? false) {
                        monitor.quit(app)
                    }
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Toggle("Obre en iniciar sessió", isOn: Binding(
                        get: { monitor.launchAtLogin }, set: { monitor.setLaunchAtLogin($0) }))
                        .disabled(monitor.isUpdatingLogin)
                    if monitor.isUpdatingLogin { ProgressView().controlSize(.mini) }
                }
                Toggle("Avisa'm si la memòria està sota pressió", isOn: Binding(
                    get: { monitor.notifyOnPressure }, set: { monitor.notifyOnPressure = $0 }))
            }
            .toggleStyle(.checkbox)
            .font(.callout)

            Divider()

            HStack {
                Button("Monitor d'Activitat") {
                    NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
                }
                Spacer()
                Button("Web") {
                    NSWorkspace.shared.open(URL(string: "https://linuxbcn.com/projectes/setmefree/")!)
                }
                .help("Informació, instal·lació i desinstal·lació a linuxbcn.com")
                Spacer()
                Button("Surt") { NSApp.terminate(nil) }
            }
            .buttonStyle(.borderless)
        }
        .padding(14)
        .frame(width: 320)
        .onAppear { monitor.panelAppeared() }
        .onDisappear { monitor.panelDisappeared() }
    }

    private var memoryIsFine: Bool {
        guard let s = monitor.stats else { return false }
        return s.pressure == .normal && s.cached < 500 * 1_048_576
    }

    @ViewBuilder
    private var purgeSection: some View {
        HStack {
            Button {
                monitor.purge()
            } label: {
                Label(memoryIsFine ? "La memòria està bé" : "Purga la memòria",
                      systemImage: "sparkles")
                    .frame(maxWidth: .infinity)
            }
            .controlSize(.large)
            .disabled(monitor.isPurging)
            if monitor.isPurging { ProgressView().controlSize(.small) }
        }
        if let result = monitor.lastResult {
            Text(result).font(.caption).foregroundStyle(.secondary)
        }
    }
}
