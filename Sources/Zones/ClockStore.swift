import AppKit
import Foundation

/// Holds the user's clocks and settings, and saves them to disk.
@MainActor
final class ClockStore: ObservableObject {
    @Published var cities: [City] = [] {
        didSet { guard loaded else { return }; save() }
    }
    @Published var pinnedID: UUID? {
        didSet { defaults.set(pinnedID?.uuidString, forKey: "pinnedID") }
    }
    @Published var menuBarStyle: MenuBarStyle {
        didSet { defaults.set(menuBarStyle.rawValue, forKey: "menuBarStyle") }
    }
    @Published var menuBarName: Bool {
        didSet { defaults.set(menuBarName, forKey: "menuBarName") }
    }
    @Published var menuBarSeconds: Bool {
        didSet { defaults.set(menuBarSeconds, forKey: "menuBarSeconds") }
    }
    @Published var use24h: Bool {
        didSet { defaults.set(use24h, forKey: "use24h") }
    }

    /// "Plan" mode slides every clock forward or back to find a time that suits everyone.
    @Published var mode: Mode = .now {
        didSet { if mode == .now { shiftMinutes = 0 } }
    }
    @Published var shiftMinutes: Double = 0

    /// Non-nil while the editor is showing. `isNew` tells add from edit.
    @Published var draft: City?
    @Published var isNew = false
    /// Bumped to ask the popover to focus its first field.
    @Published var focusToken = 0

    private let defaults = UserDefaults.standard
    private var loaded = false
    private let dataDir: URL = {
        // Snapshot and capture runs get their own folder so they can never touch real clocks.
        let env = ProcessInfo.processInfo.environment
        if let snap = env["ZONES_SNAPSHOT_DIR"] ?? env["ZONES_CAPTURE_DIR"] {
            let dir = URL(fileURLWithPath: snap).appendingPathComponent("data", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            return dir
        }
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Zones", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()
    private var fileURL: URL { dataDir.appendingPathComponent("clocks.json") }
    private var backupURL: URL { dataDir.appendingPathComponent("clocks.backup.json") }

    init() {
        pinnedID = defaults.string(forKey: "pinnedID").flatMap(UUID.init(uuidString:))
        menuBarStyle = MenuBarStyle(rawValue: defaults.string(forKey: "menuBarStyle") ?? "") ?? .flagAndTime
        menuBarName = defaults.object(forKey: "menuBarName") as? Bool ?? false
        menuBarSeconds = defaults.object(forKey: "menuBarSeconds") as? Bool ?? false
        use24h = defaults.object(forKey: "use24h") as? Bool ?? Self.systemUses24h
        load()
        loaded = true
    }

    private static var systemUses24h: Bool {
        !(DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current) ?? "").contains("a")
    }

    // MARK: - Queries

    /// The moment every clock shows: now, or now plus the plan slider.
    func displayDate(_ now: Date) -> Date { now.addingTimeInterval(shiftMinutes * 60) }

    /// The big clock at the top and in the menu bar: the pinned one, else the first that isn't on the Mac's own time.
    func featured(_ now: Date) -> City? {
        if let pinnedID, let pinned = cities.first(where: { $0.id == pinnedID }) { return pinned }
        return cities.first { !$0.isLocal(now) } ?? cities.first
    }

    func others(_ now: Date) -> [City] {
        let f = featured(now)?.id
        return cities.filter { $0.id != f }
    }

    /// Plain text of every clock, for pasting into a chat or an invite.
    func copyTimes(_ now: Date) {
        let date = displayDate(now)
        let lines = cities.map { c in
            "\(c.flag) \(c.name): \(TimeText.time(date, in: c.timeZone, use24h: use24h)), \(TimeText.date(date, in: c.timeZone))"
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(lines.joined(separator: "\n"), forType: .string)
    }

    // MARK: - Editing

    func startNew() {
        let used = Set(cities.map(\.tint))
        let tint = Tint.allCases.first { !used.contains($0) } ?? Tint.allCases.randomElement() ?? .blue
        draft = City(name: "", timeZoneID: "", flag: "🌐", tint: tint)
        isNew = true
        focusToken += 1
    }

    func startEditing(_ city: City) {
        draft = city
        isNew = false
        focusToken += 1
    }

    func commit(_ city: City) {
        guard draft != nil, TimeZone(identifier: city.timeZoneID) != nil else { return }
        var c = city
        c.name = c.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if c.name.isEmpty { c.name = Places.cityName(c.timeZoneID) }
        if c.flag.isEmpty { c.flag = "🌐" }
        if let i = cities.firstIndex(where: { $0.id == c.id }) {
            cities[i] = c
        } else {
            cities.append(c)
        }
        draft = nil
    }

    func cancelDraft() { draft = nil }

    func delete(_ id: UUID) {
        cities.removeAll { $0.id == id }
        if pinnedID == id { pinnedID = nil }
        if draft?.id == id { draft = nil }
    }

    func togglePin(_ id: UUID) {
        pinnedID = pinnedID == id ? nil : id
    }

    func move(_ id: UUID, by step: Int) {
        guard let i = cities.firstIndex(where: { $0.id == id }) else { return }
        let j = i + step
        guard cities.indices.contains(j) else { return }
        cities.swapAt(i, j)
    }

    // MARK: - Persistence

    private func load() {
        let fm = FileManager.default
        guard fm.fileExists(atPath: fileURL.path) else {
            // First launch: the Mac's own city plus a few far-away ones, so the popover isn't empty.
            let here = Places.place(for: .current)
            var list = [City(name: here.name, timeZoneID: here.timeZoneID, flag: here.flag, tint: .blue)]
            let extras: [(String, Tint)] = [("Tokyo", .pink), ("São Paulo", .green), ("New York", .orange)]
            for (name, tint) in extras {
                guard let p = Places.all.first(where: { $0.name == name }), p.timeZoneID != here.timeZoneID else { continue }
                list.append(City(name: p.name, timeZoneID: p.timeZoneID, flag: p.flag, tint: tint))
            }
            cities = list
            // Save straight away so the starter cities keep their ids, and a pin on one survives a restart.
            save()
            return
        }
        if let data = try? Data(contentsOf: fileURL), let saved = try? JSONDecoder().decode([City].self, from: data) {
            cities = saved
            return
        }
        // The file exists but can't be read: keep a copy instead of ever overwriting it.
        let stamp = ISO8601DateFormatter().string(from: .now).replacingOccurrences(of: ":", with: "-")
        try? fm.copyItem(at: fileURL, to: dataDir.appendingPathComponent("clocks.unreadable-\(stamp).json"))
        if let data = try? Data(contentsOf: backupURL), let saved = try? JSONDecoder().decode([City].self, from: data) {
            cities = saved
        }
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(cities), (try? JSONDecoder().decode([City].self, from: data)) != nil else { return }
        // Keep the previous version as a one-step backup.
        let fm = FileManager.default
        if fm.fileExists(atPath: fileURL.path) {
            try? fm.removeItem(at: backupURL)
            try? fm.copyItem(at: fileURL, to: backupURL)
        }
        try? data.write(to: fileURL, options: .atomic)
    }
}
