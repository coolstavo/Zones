import SwiftUI

/// Add or edit a city, inline in the popover.
struct EditorView: View {
    @ObservedObject var store: ClockStore
    @FocusState private var focus: Field?
    @State private var confirmDelete = false
    @State private var query = ""
    @State private var resultsHeight: CGFloat = 120

    private enum Field { case name, search }
    private let card = RoundedRectangle(cornerRadius: 18, style: .continuous)

    /// The editor works on its own copy, so fields that write once more while the view closes can't reopen it.
    @State private var working: City
    /// The name the last picked place filled in, so picking another place replaces it but a custom name stays.
    @State private var autoName: String

    init(store: ClockStore) {
        self.store = store
        let start = store.draft ?? City(name: "", timeZoneID: "", flag: "🌐", tint: .blue)
        _working = State(initialValue: start)
        _autoName = State(initialValue: Places.all.contains { $0.name == start.name } ? start.name : "")
    }

    private var hasZone: Bool { TimeZone(identifier: working.timeZoneID) != nil }

    var body: some View {
        let tint = working.tint.color
        VStack(spacing: 12) {
            header
            nameCard(tint: tint)
            searchCard(tint: tint)
            colourCard
            footer
        }
        .tint(tint)
        .onChange(of: store.focusToken) { focusFirst() }
        .onAppear { focusFirst() }
    }

    private func focusFirst() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { focus = store.isNew ? .search : .name }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 10) {
            Button { store.cancelDraft() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 32, height: 32)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .circle)
            .help("Back  esc")

            Text(store.isNew ? "Add city" : "Edit city")
                .font(.system(size: 15, weight: .semibold))
            Spacer()
            if !store.isNew {
                Button(role: .destructive) { confirmDelete = true } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.red)
                        .frame(width: 32, height: 32)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
                .help("Delete")
                .confirmationDialog("Delete “\(working.name)”?", isPresented: $confirmDelete) {
                    Button("Delete", role: .destructive) { store.delete(working.id) }
                }
            }
        }
    }

    // MARK: - Name + flag

    private func nameCard(tint: Color) -> some View {
        HStack(spacing: 10) {
            TextField("", text: flagBinding, prompt: Text("🌐"))
                .textFieldStyle(.plain)
                .font(.system(size: 22))
                .multilineTextAlignment(.center)
                .frame(width: 44, height: 44)
                .background(Circle().fill(tint.opacity(0.18)))
                .help("Type or paste any emoji (⌃⌘Space opens the picker)")
            VStack(alignment: .leading, spacing: 2) {
                TextField("Name", text: $working.name, prompt: Text(hasZone ? Places.cityName(working.timeZoneID) : "Name, like Tokyo or Mom"))
                    .textFieldStyle(.plain)
                    .font(.system(size: 15, weight: .medium))
                    .focused($focus, equals: .name)
                    .onSubmit { save() }
                Text(hasZone ? zoneLine(working.timeZone) : "Pick a place below")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(card.fill(.background.opacity(0.6)))
        .overlay(card.strokeBorder(.primary.opacity(0.08)))
    }

    /// "Asia/Tokyo · JST · UTC+9".
    private func zoneLine(_ tz: TimeZone) -> String {
        // Skip abbreviations like "GMT+9" that only repeat the UTC offset next to them.
        let abbreviation = tz.abbreviation(for: .now).flatMap { $0.hasPrefix("GMT") ? nil : $0 } ?? ""
        return [tz.identifier.replacingOccurrences(of: "_", with: " "), abbreviation, TimeText.utc(tz, at: .now)]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    /// Keeps only the last character typed, so the field always holds a single emoji.
    private var flagBinding: Binding<String> {
        Binding(
            get: { working.flag },
            set: { new in if let last = new.last { working.flag = String(last) } }
        )
    }

    // MARK: - Search

    private func searchCard(tint: Color) -> some View {
        let results = Places.search(query)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(query.isEmpty ? "POPULAR" : "TIME ZONE")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(tint)
                Spacer()
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                TextField("Search", text: $query, prompt: Text("City, country or zone (JST, CET…)"))
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .frame(width: 200)
                    .focused($focus, equals: .search)
                    .onSubmit { if let first = results.first { pick(first) } }
            }
            if results.isEmpty {
                Text("No place matches “\(query)”")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            } else {
                ScrollView {
                    VStack(spacing: 1) {
                        ForEach(results) { placeRow($0, tint: tint) }
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { resultsHeight = $0 }
                }
                .scrollIndicators(.automatic)
                .frame(height: min(resultsHeight, 190))
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            card.fill(LinearGradient(colors: [tint.opacity(0.16), tint.opacity(0.04)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(card.strokeBorder(tint.opacity(0.22)))
    }

    private func placeRow(_ p: Place, tint: Color) -> some View {
        let selected = working.timeZoneID == p.timeZoneID && (working.name == p.name || autoName == p.name)
        let now = Date()
        return Button { pick(p) } label: {
            HStack(spacing: 8) {
                Text(p.flag).font(.system(size: 15))
                VStack(alignment: .leading, spacing: 0) {
                    Text(p.name).font(.system(size: 12, weight: .semibold)).lineLimit(1)
                    if !p.country.isEmpty {
                        Text(p.country).font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                Spacer(minLength: 6)
                Text(TimeText.offset(p.timeZone.secondsFromGMT(for: now) - TimeZone.current.secondsFromGMT(for: now)))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(TimeText.time(now, in: p.timeZone, use24h: store.use24h))
                    .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                    .frame(minWidth: 44, alignment: .trailing)
                if selected {
                    Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(tint)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(selected ? tint.opacity(0.18) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func pick(_ p: Place) {
        withAnimation(.snappy) {
            if working.name.trimmingCharacters(in: .whitespaces).isEmpty || working.name == autoName {
                working.name = p.name
            }
            autoName = p.name
            working.timeZoneID = p.timeZoneID
            working.flag = p.flag
        }
    }

    // MARK: - Colour

    private var colourCard: some View {
        HStack(spacing: 8) {
            Text("COLOUR")
                .font(.system(size: 10, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(.secondary)
            Spacer()
            ForEach(Tint.allCases) { t in
                let selected = working.tint == t
                Button { withAnimation(.snappy) { working.tint = t } } label: {
                    Circle()
                        .fill(t.color.gradient)
                        .frame(width: 18, height: 18)
                        .overlay(Circle().strokeBorder(.white.opacity(selected ? 0.9 : 0), lineWidth: 2))
                        .padding(3)
                        .overlay(Circle().strokeBorder(t.color.opacity(selected ? 0.8 : 0), lineWidth: 1.5))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(t.rawValue.capitalized)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(card.fill(.background.opacity(0.6)))
        .overlay(card.strokeBorder(.primary.opacity(0.08)))
    }

    // MARK: - Footer

    private var footer: some View {
        HStack(spacing: 8) {
            Text(summary)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer(minLength: 0)
            // Neutral glass, so only the main button carries the city's colour.
            Button { store.cancelDraft() } label: {
                Text("Cancel")
                    .font(.system(size: 12, weight: .medium))
                    .padding(.horizontal, 12)
                    .frame(height: 28)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .capsule)
            .keyboardShortcut(.cancelAction)
            Button(action: save) {
                HStack(spacing: 5) {
                    Text(store.isNew ? "Add" : "Save")
                    Image(systemName: "return").font(.system(size: 10, weight: .bold)).opacity(0.7)
                }
                .font(.system(size: 12, weight: .semibold))
            }
            .buttonStyle(.glassProminent)
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(!hasZone)
            .help("Save  ⌘↩")
        }
    }

    private func save() {
        guard hasZone else { focus = .search; return }
        store.commit(working)
    }

    private var summary: String {
        guard hasZone else { return "Choose a place first" }
        let now = Date()
        let time = TimeText.time(now, in: working.timeZone, use24h: store.use24h)
        let offset = working.offset(now)
        return offset == 0 ? "\(time) there, same as here" : "\(time) there · \(TimeText.offset(offset))"
    }
}
