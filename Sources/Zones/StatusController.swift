import AppKit
import Carbon
import Combine
import ServiceManagement
import SwiftUI

@MainActor
final class StatusController: NSObject, NSPopoverDelegate {
    private let statusItem: NSStatusItem
    private let popover = NSPopover()
    private let store = ClockStore()
    private var hotKeys: [HotKey] = []
    private var settingsWindow: NSWindow?
    private var ticker: Timer?
    private var observation: AnyCancellable?
    private var zoneObserver: NSObjectProtocol?

    override init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        if let button = statusItem.button {
            button.imagePosition = .imageLeading
            button.target = self
            button.action = #selector(statusItemClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        let hosting = NSHostingController(
            rootView: ClocksView(store: store, openSettings: { [weak self] in self?.showSettings() })
        )
        hosting.sizingOptions = [.preferredContentSize]
        popover.contentViewController = hosting

        hotKeys.append(HotKey(keyCode: UInt32(kVK_ANSI_G), modifiers: UInt32(cmdKey | optionKey), id: 1) { [weak self] in
            self?.togglePopover()
        })

        // Redraw the menu bar title whenever the store changes, when the Mac changes zone, and on every second.
        observation = store.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { self?.refreshTitle() }
        }
        zoneObserver = NotificationCenter.default.addObserver(forName: .NSSystemTimeZoneDidChange, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                NSTimeZone.resetSystemTimeZone()
                self?.refreshTitle()
            }
        }
        // Fire on the whole second so the menu bar never lags the system clock.
        let next = Date(timeIntervalSince1970: (Date().timeIntervalSince1970).rounded(.up) + 0.02)
        let timer = Timer(fire: next, interval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshTitle() }
        }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
        refreshTitle()

        runSnapshotIfRequested()
        runCaptureIfRequested()
    }

    // MARK: - Menu bar title

    private func refreshTitle() {
        guard let button = statusItem.button else { return }
        let now = Date()
        let city = store.featured(now)
        let style = store.menuBarStyle

        let showIcon = style != .flagAndTime || city == nil
        button.image = showIcon ? NSImage(systemSymbolName: "globe", accessibilityDescription: "Zones") : nil

        guard let city, style != .iconOnly else {
            button.attributedTitle = NSAttributedString(string: "")
            button.toolTip = city.map(tooltip) ?? "Zones"
            return
        }
        let time = TimeText.time(now, in: city.timeZone, use24h: store.use24h, seconds: store.menuBarSeconds)
        let name = store.menuBarName ? "\(city.name) " : ""
        let text = style == .flagAndTime ? "\(city.flag) \(name)\(time)" : " \(name)\(time)"
        button.attributedTitle = NSAttributedString(string: text, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .medium),
        ])
        button.toolTip = tooltip(city)
    }

    private func tooltip(_ city: City) -> String {
        let now = Date()
        return "\(city.name) · \(TimeText.date(now, in: city.timeZone)) · \(TimeText.offset(city.offset(now)))"
    }

    // MARK: - Status item

    @objc private func statusItemClicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showMenu()
        } else {
            togglePopover()
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: "Open Zones  ⌥⌘G", action: #selector(menuOpen), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Add City…", action: #selector(menuNew), keyEquivalent: "").target = self
        menu.addItem(.separator())
        // Every clock at a glance, without opening the popover.
        let now = Date()
        for c in store.cities {
            let item = menu.addItem(withTitle: "\(c.flag)  \(c.name)   \(TimeText.time(now, in: c.timeZone, use24h: store.use24h))",
                                    action: nil, keyEquivalent: "")
            item.isEnabled = false
        }
        if !store.cities.isEmpty { menu.addItem(.separator()) }
        menu.addItem(withTitle: "Settings…", action: #selector(menuSettings), keyEquivalent: ",").target = self
        let login = menu.addItem(withTitle: "Launch at Login", action: #selector(menuToggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Zones", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuOpen() { showPopover() }
    @objc private func menuNew() { store.startNew(); showPopover() }
    @objc private func menuSettings() { showSettings() }
    @objc private func menuToggleLogin() {
        let enabled = SMAppService.mainApp.status == .enabled
        try? (enabled ? SMAppService.mainApp.unregister() : SMAppService.mainApp.register())
    }

    // MARK: - Popover

    private func togglePopover() {
        if popover.isShown { popover.performClose(nil) } else { showPopover() }
    }

    private func showPopover() {
        guard let button = statusItem.button else { return }
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
        popover.contentViewController?.view.window?.makeKey()
        store.focusToken += 1
    }

    func popoverDidClose(_ notification: Notification) {
        // Closing mid-edit throws the unsaved draft away, like pressing Cancel. Plan mode snaps back to now.
        store.cancelDraft()
        store.mode = .now
    }

    // MARK: - Settings

    private func showSettings() {
        if settingsWindow == nil {
            let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView],
                                  backing: .buffered, defer: false)
            window.title = "Zones Settings"
            window.titlebarAppearsTransparent = true
            window.toolbarStyle = .unified
            window.contentViewController = NSHostingController(rootView: SettingsView(store: store))
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        popover.performClose(nil)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    // MARK: - Layout snapshots (development aid, only when ZONES_SNAPSHOT_DIR is set)

    private func runSnapshotIfRequested() {
        guard let dir = ProcessInfo.processInfo.environment["ZONES_SNAPSHOT_DIR"] else { return }
        // Popover windows can't be captured off-screen, so the same view goes into a plain window.
        let window = NSWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: false)
        let hosting = NSHostingController(rootView: ClocksView(store: store, openSettings: {}))
        hosting.sizingOptions = [.preferredContentSize]
        window.contentViewController = hosting
        func step(_ delay: Double, _ work: @escaping () -> Void) {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { MainActor.assumeIsolated(work) }
        }
        step(0.5) { window.orderFront(nil) }
        step(2.0) { [self] in
            snapshot(window.contentView, to: "\(dir)/popover.png")
            print("CHECK cities: \(store.cities.map(\.name)), featured: \(store.featured(.now)?.name ?? "none")")
            print("CHECK menu bar: \(statusItem.button?.attributedTitle.string ?? "")")
            store.mode = .plan
            store.shiftMinutes = 180
        }
        step(3.5) { [self] in
            snapshot(window.contentView, to: "\(dir)/plan.png")
            store.mode = .now
            print("CHECK plan resets: \(store.shiftMinutes == 0)")
            store.startNew()
        }
        step(5.0) { [self] in
            snapshot(window.contentView, to: "\(dir)/editor.png")
            print("CHECK search jst: \(Places.search("jst").prefix(3).map(\.name)), cet: \(Places.search("CET").prefix(3).map(\.name))")
            print("CHECK search 'sao': \(Places.search("sao").prefix(3).map(\.name))")
            print("CHECK search 'kathmandu' offset: \(Places.search("kathmandu").first.map { TimeText.utc($0.timeZone, at: .now) } ?? "none")")
            // A new city without a place must not be saved.
            let before = store.cities.count
            if let d = store.draft { store.commit(d) }
            print("CHECK empty city refused: \(store.cities.count == before), editor still open: \(store.draft != nil)")
            if var d = store.draft, let p = Places.search("Lisbon").first {
                d.name = p.name; d.timeZoneID = p.timeZoneID; d.flag = p.flag
                store.commit(d)
            }
            print("CHECK add Lisbon: \(store.cities.count == before + 1), editor closed: \(store.draft == nil)")
            if let last = store.cities.last { store.delete(last.id) }
            print("CHECK delete: \(store.cities.count == before)")
        }
        step(6.5) { [self] in
            window.orderOut(nil)
            showSettings()
        }
        step(8.0) { [self] in
            snapshot(settingsWindow?.contentView, to: "\(dir)/settings.png")
            NSApp.terminate(nil)
        }
    }

    /// README screenshots of the real popover, glass included: Zones photographs its own windows.
    /// Only when ZONES_CAPTURE_DIR is set. Uses its own demo clocks, never the real ones.
    private func runCaptureIfRequested() {
        guard let dir = ProcessInfo.processInfo.environment["ZONES_CAPTURE_DIR"] else { return }
        func step(_ delay: Double, _ work: @escaping () -> Void) {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { MainActor.assumeIsolated(work) }
        }
        // Demo clocks (settings like the pin are shared with the real app, so they are only read, never written)
        // and a popover that stays open while nothing else is focused.
        for (name, tint) in [("Amsterdam", Tint.purple), ("Sydney", Tint.teal)] where !store.cities.contains(where: { $0.name == name }) {
            if let p = Places.all.first(where: { $0.name == name }) {
                store.cities.append(City(name: p.name, timeZoneID: p.timeZoneID, flag: p.flag, tint: tint))
            }
        }
        popover.behavior = .applicationDefined
        step(1.0) { [self] in showPopover() }
        step(2.5) { [self] in capture(popover.contentViewController?.view.window, to: "\(dir)/popover.png") }
        step(3.0) { [self] in store.mode = .plan; store.shiftMinutes = 180 }
        step(4.5) { [self] in capture(popover.contentViewController?.view.window, to: "\(dir)/plan.png") }
        step(5.0) { [self] in
            store.mode = .now
            store.startNew()
            if let london = Places.all.first(where: { $0.name == "London" }) {
                store.draft?.name = london.name; store.draft?.timeZoneID = london.timeZoneID; store.draft?.flag = london.flag
            }
        }
        step(6.5) { [self] in capture(popover.contentViewController?.view.window, to: "\(dir)/editor.png") }
        step(7.0) { [self] in store.cancelDraft(); showSettings() }
        step(8.5) { [self] in capture(settingsWindow, to: "\(dir)/settings.png"); NSApp.terminate(nil) }
    }

    private func capture(_ window: NSWindow?, to path: String) {
        // Focused windows draw their buttons in full colour; give the capture that look.
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
        typealias CreateImage = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        guard let window,
              let handle = dlopen(nil, RTLD_NOW), let sym = dlsym(handle, "CGWindowListCreateImage") else {
            print("CAPTURE \(path): unavailable"); return
        }
        let create = unsafeBitCast(sym, to: CreateImage.self)
        // .optionIncludingWindow = 8, .bestResolution = 8 in image options.
        guard let image = create(.null, 8, UInt32(window.windowNumber), 8)?.takeRetainedValue() else {
            print("CAPTURE \(path): refused"); return
        }
        let rep = NSBitmapImageRep(cgImage: image)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
        print("CAPTURE \(path): \(image.width)x\(image.height)")
    }

    private func snapshot(_ view: NSView?, to path: String) {
        // Glass materials are composited by the window server, so they show up flat here.
        guard let view, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
