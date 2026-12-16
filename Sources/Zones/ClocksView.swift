import SwiftUI

/// The popover: a hero card for the featured city, a list of the rest, the plan slider and the inline editor.
struct ClocksView: View {
    @ObservedObject var store: ClockStore
    var openSettings: () -> Void

    @Namespace private var glassSpace
    @State private var listHeight: CGFloat = 60
    @State private var copied = false

    private let card = RoundedRectangle(cornerRadius: 18, style: .continuous)

    var body: some View {
        VStack(spacing: 12) {
            if store.draft != nil {
                EditorView(store: store)
                    .id(store.draft?.id)
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .trailing)).combined(with: .opacity))
            } else {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    listContent(now: context.date)
                }
                .transition(.asymmetric(insertion: .move(edge: .leading), removal: .move(edge: .leading)).combined(with: .opacity))
            }
        }
        .frame(width: 372)
        .padding(14)
        .animation(.smooth(duration: 0.3), value: store.draft != nil)
        .animation(.smooth(duration: 0.28), value: store.mode)
        .animation(.smooth(duration: 0.28), value: store.cities)
        .animation(.smooth(duration: 0.28), value: store.pinnedID)
    }

    // MARK: - List

    @ViewBuilder
    private func listContent(now: Date) -> some View {
        let date = store.displayDate(now)
        VStack(spacing: 12) {
            header(now: now)
            if let hero = store.featured(now) {
                heroCard(hero, date: date)
                if store.mode == .plan { planCard(now: now) }
                rows(store.others(now), date: date)
            } else {
                emptyState
            }
            footer(now: now)
        }
    }

    private func header(now: Date) -> some View {
        HStack(spacing: 10) {
            GlassEffectContainer(spacing: 14) {
                HStack(spacing: 6) {
                    ForEach(Mode.allCases) { mode in
                        modePill(mode, detail: mode == .now
                                 ? TimeText.time(now, in: .current, use24h: store.use24h)
                                 : (store.shiftMinutes == 0 ? nil : TimeText.offset(Int(store.shiftMinutes) * 60)))
                            .glassEffectID(mode.rawValue, in: glassSpace)
                    }
                }
            }
            Spacer(minLength: 0)
            circleButton("plus", help: "Add city  ⌘N") { store.startNew() }
                .keyboardShortcut("n", modifiers: .command)
            circleButton("gearshape", help: "Settings  ⌘,", action: openSettings)
                .keyboardShortcut(",", modifiers: .command)
        }
    }

    private func modePill(_ mode: Mode, detail: String?) -> some View {
        let selected = store.mode == mode
        return Button {
            store.mode = mode
        } label: {
            HStack(spacing: 6) {
                if mode == .plan { Image(systemName: "slider.horizontal.below.rectangle").font(.system(size: 11, weight: .semibold)) }
                Text(mode.label)
                if let detail {
                    Text(detail)
                        .font(.system(size: 10, weight: .bold).monospacedDigit())
                        .foregroundStyle(selected ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                        .contentTransition(.numericText())
                }
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(selected ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
            .padding(.horizontal, 14)
            .frame(minHeight: 32)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .glassEffect(selected ? .regular.tint(.accentColor.opacity(0.25)).interactive() : .regular.interactive(), in: .capsule)
        .help(mode == .now ? "Live time everywhere" : "Slide the clocks to plan a call")
    }

    // MARK: - Hero

    private func heroCard(_ c: City, date: Date) -> some View {
        let pinned = store.pinnedID == c.id
        let tz = c.timeZone
        let parts = TimeText.parts(date, in: tz, use24h: store.use24h)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(c.flag).font(.system(size: 18))
                VStack(alignment: .leading, spacing: 1) {
                    Text(c.name.uppercased())
                        .font(.system(size: 11, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(c.tint.color)
                        .lineLimit(1)
                    Text(subtitle(c, date: date, long: true))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Button { store.startEditing(c) } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
                .help("Edit")
                pinButton(c, pinned: pinned)
            }

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(parts.main)
                    .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText())
                if store.mode == .now {
                    Text(":" + parts.seconds)
                        .font(.system(size: 22, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                }
                if let suffix = parts.suffix {
                    Text(suffix)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.secondary)
                        .padding(.leading, 4)
                }
                Spacer(minLength: 0)
                Image(systemName: c.isDaytime(date) ? "sun.max.fill" : "moon.stars.fill")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(c.isDaytime(date) ? AnyShapeStyle(Color.orange.gradient) : AnyShapeStyle(Color.indigo.gradient))
                    .symbolRenderingMode(.hierarchical)
                    .contentTransition(.symbolEffect(.replace))
            }
            .animation(.snappy, value: Int(date.timeIntervalSince1970))

            DayStrip(progress: c.dayProgress(date), tint: c.tint.color)
        }
        .padding(14)
        .background(card.fill(LinearGradient(colors: [c.tint.color.opacity(0.2), c.tint.color.opacity(0.05)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing)))
        .overlay(card.strokeBorder(c.tint.color.opacity(0.25)))
        .contentShape(card)
        .onTapGesture { store.startEditing(c) }
        .contextMenu { rowMenu(c) }
        .help("Click to edit")
    }

    /// "Thu 17 Dec · Tomorrow · +8 h", or "Here" for the Mac's own zone.
    private func subtitle(_ c: City, date: Date, long: Bool) -> String {
        let offset = c.offset(date)
        var bits: [String] = []
        if long { bits.append(TimeText.date(date, in: c.timeZone)) }
        let shift = c.dayShift(date)
        if shift != 0 || long { bits.append(TimeText.day(shift)) }
        bits.append(offset == 0 ? "Here" : TimeText.offset(offset))
        return bits.joined(separator: " · ")
    }

    // MARK: - Plan

    private func planCard(now: Date) -> some View {
        let minutes = Int(store.shiftMinutes)
        let here = store.displayDate(now)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("PLAN A TIME")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.tint)
                Spacer()
                Text(TimeText.shift(minutes: minutes))
                    .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText())
                Button { withAnimation(.smooth) { store.shiftMinutes = 0 } } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 10, weight: .bold))
                        .frame(width: 24, height: 24)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
                .disabled(minutes == 0)
                .opacity(minutes == 0 ? 0.4 : 1)
                .help("Back to now")
            }
            Slider(value: $store.shiftMinutes, in: -720...720, step: 15)
                .controlSize(.small)
            HStack {
                Text("−12 h")
                Spacer()
                Text("Here: \(TimeText.time(here, in: .current, use24h: store.use24h)), \(TimeText.date(here, in: .current))")
                    .foregroundStyle(.primary)
                Spacer()
                Text("+12 h")
            }
            .font(.system(size: 10, weight: .medium).monospacedDigit())
            .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(card.fill(.background.opacity(0.6)))
        .overlay(card.strokeBorder(.primary.opacity(0.08)))
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    // MARK: - Rows

    @ViewBuilder
    private func rows(_ items: [City], date: Date) -> some View {
        if !items.isEmpty {
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(items) { c in
                        CityRow(city: c, date: date, use24h: store.use24h, plan: store.mode == .plan,
                                subtitle: subtitle(c, date: date, long: false), pinned: store.pinnedID == c.id,
                                onPin: { store.togglePin(c.id) }, onEdit: { store.startEditing(c) })
                            .onTapGesture { store.startEditing(c) }
                            .contextMenu { rowMenu(c) }
                    }
                }
                .padding(4)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { listHeight = $0 }
            }
            .scrollIndicators(.automatic)
            .frame(height: min(listHeight, 300))
            .background(card.fill(.background.opacity(0.6)))
            .overlay(card.strokeBorder(.primary.opacity(0.08)))
        }
    }

    @ViewBuilder
    private func rowMenu(_ c: City) -> some View {
        Button(store.pinnedID == c.id ? "Unpin from Menu Bar" : "Pin to Menu Bar") { store.togglePin(c.id) }
        Button("Edit…") { store.startEditing(c) }
        Divider()
        Button("Move Up") { store.move(c.id, by: -1) }
            .disabled(store.cities.first?.id == c.id)
        Button("Move Down") { store.move(c.id, by: 1) }
            .disabled(store.cities.last?.id == c.id)
        Divider()
        Button("Delete", role: .destructive) { store.delete(c.id) }
    }

    private func pinButton(_ c: City, pinned: Bool) -> some View {
        Button { store.togglePin(c.id) } label: {
            Image(systemName: pinned ? "pin.fill" : "pin")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(pinned ? AnyShapeStyle(c.tint.color) : AnyShapeStyle(.secondary))
                .frame(width: 28, height: 28)
                .contentShape(Circle())
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .help(pinned ? "Shown in the menu bar. Click to unpin" : "Show this one in the menu bar")
    }

    // MARK: - Empty + footer

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "globe.europe.africa")
                .font(.system(size: 26, weight: .medium))
                .foregroundStyle(.tint)
                .symbolEffect(.pulse, options: .repeating)
            Text("No clocks yet")
                .font(.system(size: 13, weight: .semibold))
            Text("Add the cities your friends, family and team live in.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
        .background(card.fill(.background.opacity(0.6)))
        .overlay(card.strokeBorder(.primary.opacity(0.08)))
    }

    private func footer(now: Date) -> some View {
        HStack(spacing: 8) {
            styleMenu
            Spacer(minLength: 0)
            Button {
                store.copyTimes(now)
                withAnimation(.snappy) { copied = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { withAnimation(.snappy) { copied = false } }
            } label: {
                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(copied ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                    .frame(width: 28, height: 28)
                    .contentShape(Circle())
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .circle)
            .disabled(store.cities.isEmpty)
            .help("Copy all times")
            Button {
                store.startNew()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus").font(.system(size: 10, weight: .bold))
                    Text("Add city")
                }
                .font(.system(size: 12, weight: .semibold))
            }
            .buttonStyle(.glassProminent)
        }
    }

    private var styleMenu: some View {
        Menu {
            Picker("Menu bar", selection: $store.menuBarStyle) {
                ForEach(MenuBarStyle.allCases) { Label($0.label, systemImage: $0.symbol).tag($0) }
            }
            .pickerStyle(.inline)
            Toggle("Show city name", isOn: $store.menuBarName)
            Toggle("Show seconds", isOn: $store.menuBarSeconds)
            Divider()
            Toggle("24-hour clock", isOn: $store.use24h)
            Button("Settings…", action: openSettings)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "menubar.rectangle")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.tint)
                Text("Menu bar")
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            .font(.system(size: 12, weight: .medium))
            .padding(.horizontal, 12)
            .frame(height: 28)
            .contentShape(Capsule())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .glassEffect(.regular.interactive(), in: .capsule)
        .help("What the menu bar shows")
    }

    private func circleButton(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 32, height: 32)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .help(help)
    }
}

/// Night, dawn, day, dusk, night, with a marker at the city's current time.
struct DayStrip: View {
    let progress: Double
    let tint: Color

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(LinearGradient(stops: [
                            .init(color: .indigo.opacity(0.75), location: 0),
                            .init(color: .indigo.opacity(0.6), location: 0.2),
                            .init(color: .orange.opacity(0.8), location: 0.29),
                            .init(color: .yellow.opacity(0.75), location: 0.42),
                            .init(color: .cyan.opacity(0.65), location: 0.55),
                            .init(color: .pink.opacity(0.8), location: 0.77),
                            .init(color: .indigo.opacity(0.6), location: 0.86),
                            .init(color: .indigo.opacity(0.75), location: 1),
                        ], startPoint: .leading, endPoint: .trailing))
                        .frame(height: 6)
                    Circle()
                        .fill(.white)
                        .frame(width: 14, height: 14)
                        .overlay(Circle().strokeBorder(tint, lineWidth: 3))
                        .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                        .offset(x: max(0, min(geo.size.width - 14, geo.size.width * progress - 7)))
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 14)
            HStack {
                ForEach(["00", "06", "12", "18", "24"], id: \.self) { label in
                    Text(label)
                    if label != "24" { Spacer() }
                }
            }
            .font(.system(size: 9, weight: .bold).monospacedDigit())
            .foregroundStyle(.tertiary)
        }
    }
}

/// One line in the list: flag badge with a ring for how far the day has gone, name, offset, time.
struct CityRow: View {
    let city: City
    let date: Date
    let use24h: Bool
    let plan: Bool
    let subtitle: String
    let pinned: Bool
    let onPin: () -> Void
    let onEdit: () -> Void
    @State private var hovering = false

    var body: some View {
        let c = city
        let parts = TimeText.parts(date, in: c.timeZone, use24h: use24h)
        HStack(spacing: 10) {
            Text(c.flag)
                .font(.system(size: 16))
                .frame(width: 34, height: 34)
                .background(Circle().fill(c.tint.color.opacity(0.18)))
                .overlay(
                    Circle().trim(from: 0, to: c.dayProgress(date))
                        .stroke(c.tint.color, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                )
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text(c.name)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                    if c.isLocal(date) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.secondary)
                    }
                }
                HStack(spacing: 4) {
                    Image(systemName: c.isDaytime(date) ? "sun.max.fill" : "moon.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(c.isDaytime(date) ? Color.orange : Color.indigo)
                    Text(subtitle)
                }
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 6)
            if hovering {
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 22, height: 22)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Edit")
                .transition(.opacity)
            }
            if pinned || hovering {
                Button(action: onPin) {
                    Image(systemName: pinned ? "pin.fill" : "pin")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(pinned ? AnyShapeStyle(c.tint.color) : AnyShapeStyle(.tertiary))
                        .frame(width: 22, height: 22)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(pinned ? "Unpin from menu bar" : "Pin to menu bar")
                .transition(.opacity)
            }
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(parts.main)
                    .font(.system(size: 15, weight: .semibold, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText())
                if let suffix = parts.suffix {
                    Text(suffix).font(.system(size: 9, weight: .bold))
                }
            }
            .foregroundStyle(c.tint.color)
            .opacity(plan && !c.isWorkingHours(date) ? 0.45 : 1)
            .help(plan ? (c.isWorkingHours(date) ? "Working hours there" : "Outside working hours there") : TimeText.utc(c.timeZone, at: date))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.primary.opacity(hovering ? 0.05 : 0)))
        .contentShape(Rectangle())
        .onHover { h in withAnimation(.smooth(duration: 0.15)) { hovering = h } }
    }
}
