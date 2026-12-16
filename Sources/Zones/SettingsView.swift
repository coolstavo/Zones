import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: ClockStore
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError = ""

    var body: some View {
        Form {
            Section { hero }

            Section {
                HStack(spacing: 10) {
                    ForEach(MenuBarStyle.allCases) { styleTile($0) }
                }
                .padding(.vertical, 2)
                Picker("Show", selection: $store.pinnedID) {
                    Text("First city in another zone").tag(UUID?.none)
                    if !store.cities.isEmpty { Divider() }
                    ForEach(store.cities) { c in
                        Text("\(c.flag)  \(c.name)").tag(UUID?.some(c.id))
                    }
                }
                Toggle("Show the city name", isOn: $store.menuBarName)
                Toggle("Show seconds", isOn: $store.menuBarSeconds)
            } header: {
                Text("Menu bar")
            } footer: {
                Text("Pin a city to always show it, or let Zones show the first one that isn't on your Mac's time.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Toggle("24-hour clock", isOn: $store.use24h)
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { setLaunchAtLogin(launchAtLogin) }
                if !loginError.isEmpty {
                    Text(loginError).font(.caption).foregroundStyle(.red)
                }
            } header: {
                Text("Behaviour")
            }

            Section("Shortcuts") {
                shortcutRow("Open Zones", keys: ["⌥", "⌘", "G"])
                shortcutRow("Add city", keys: ["⌘", "N"])
                shortcutRow("Save city", keys: ["⌘", "↩"])
                shortcutRow("Cancel editing", keys: ["esc"])
            }

            Section("About") {
                LabeledContent("Made by", value: "Gustavo Henrique Costa Araújo")
                aboutLink("gustavoworks.com", url: "https://gustavoworks.com", symbol: "safari")
                aboutLink("GitHub", url: "https://github.com/coolstavo/Zones", symbol: "chevron.left.forwardslash.chevron.right")
            }
        }
        .formStyle(.grouped)
        .frame(width: 500, height: 680)
    }

    private var hero: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 60, height: 60)
            VStack(alignment: .leading, spacing: 2) {
                Text("Zones").font(.system(size: 20, weight: .bold, design: .rounded))
                Text("Every time zone you care about, in your menu bar.").foregroundStyle(.secondary)
                Text("by Gustavo Henrique Costa Araújo").font(.caption).foregroundStyle(.secondary)
                Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")")
                    .font(.caption).foregroundStyle(.tertiary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private func styleTile(_ style: MenuBarStyle) -> some View {
        let selected = store.menuBarStyle == style
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let sample = store.featured(.now)
        let time = sample.map { TimeText.time(.now, in: $0.timeZone, use24h: store.use24h) } ?? "18:30"
        let preview: String = switch style {
        case .iconAndTime: "🌐︎ " + time
        case .flagAndTime: (sample?.flag ?? "🇯🇵") + " " + time
        case .iconOnly: "🌐︎"
        }
        return Button {
            withAnimation(.smooth) { store.menuBarStyle = style }
        } label: {
            VStack(spacing: 6) {
                Text(preview)
                    .font(.system(size: 13, weight: .medium).monospacedDigit())
                    .padding(.horizontal, 8)
                    .frame(height: 22)
                    .background(Capsule().fill(.primary.opacity(0.07)))
                Text(style.label).font(.system(size: 11, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(shape.fill(selected ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.035)))
            .overlay(shape.strokeBorder(selected ? Color.accentColor.opacity(0.9) : Color.primary.opacity(0.08),
                                        lineWidth: selected ? 1.5 : 1))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
    }

    private func aboutLink(_ title: String, url: String, symbol: String) -> some View {
        Link(destination: URL(string: url)!) { Label(title, systemImage: symbol) }.font(.callout)
    }

    private func shortcutRow(_ title: String, keys: [String]) -> some View {
        LabeledContent(title) {
            HStack(spacing: 3) {
                ForEach(Array(keys.enumerated()), id: \.offset) { _, key in
                    Text(key)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .frame(minWidth: 20, minHeight: 20)
                        .padding(.horizontal, 3)
                        .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(.quaternary))
                        .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(.primary.opacity(0.1)))
                }
            }
        }
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginError = ""
        } catch {
            loginError = error.localizedDescription
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}
