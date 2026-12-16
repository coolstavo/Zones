import SwiftUI

/// One clock in the list: a place, its time zone, a flag and a colour.
struct City: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var timeZoneID: String
    var flag: String
    var tint: Tint

    var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }

    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = timeZone
        return c
    }

    /// Seconds this city is ahead of (positive) or behind (negative) the Mac's own clock.
    func offset(_ date: Date) -> Int {
        timeZone.secondsFromGMT(for: date) - TimeZone.current.secondsFromGMT(for: date)
    }

    /// True when this city keeps the same clock as the Mac.
    func isLocal(_ date: Date) -> Bool { offset(date) == 0 }

    func hour(_ date: Date) -> Int { calendar.component(.hour, from: date) }

    /// 0 at midnight, 1 at the next midnight, in this city.
    func dayProgress(_ date: Date) -> Double {
        let start = calendar.startOfDay(for: date)
        return min(1, max(0, date.timeIntervalSince(start) / 86400))
    }

    func isDaytime(_ date: Date) -> Bool { (7..<19).contains(hour(date)) }

    /// Working hours, the time most people can take a call.
    func isWorkingHours(_ date: Date) -> Bool { (9..<18).contains(hour(date)) }

    /// -1 when the city is still on yesterday, +1 when it is already tomorrow, 0 for the same day.
    func dayShift(_ date: Date) -> Int {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        func day(_ cal: Calendar) -> Date {
            utc.date(from: cal.dateComponents([.year, .month, .day], from: date)) ?? date
        }
        var local = Calendar(identifier: .gregorian)
        local.timeZone = .current
        return utc.dateComponents([.day], from: day(local), to: day(calendar)).day ?? 0
    }
}

enum Tint: String, Codable, CaseIterable, Identifiable {
    case blue, purple, pink, red, orange, yellow, green, teal
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .blue: .blue
        case .purple: .purple
        case .pink: .pink
        case .red: .red
        case .orange: .orange
        case .yellow: .yellow
        case .green: .green
        case .teal: .teal
        }
    }
}

enum MenuBarStyle: String, CaseIterable, Identifiable {
    case iconAndTime, flagAndTime, iconOnly
    var id: String { rawValue }
    var label: String {
        switch self {
        case .iconAndTime: "Icon and time"
        case .flagAndTime: "Flag and time"
        case .iconOnly: "Icon only"
        }
    }
    var symbol: String {
        switch self {
        case .iconAndTime: "globe"
        case .flagAndTime: "flag"
        case .iconOnly: "circle.dashed"
        }
    }
}

enum Mode: String, CaseIterable, Identifiable {
    case now, plan
    var id: String { rawValue }
    var label: String { self == .now ? "Now" : "Plan" }
}

// MARK: - Formatting

enum TimeText {
    private static var cache: [String: DateFormatter] = [:]

    private static func formatter(_ format: String, _ tz: TimeZone, template: Bool = false) -> DateFormatter {
        let key = "\(format)|\(tz.identifier)|\(template)"
        if let f = cache[key] { return f }
        let f = DateFormatter()
        f.timeZone = tz
        if template { f.setLocalizedDateFormatFromTemplate(format) } else { f.dateFormat = format }
        cache[key] = f
        return f
    }

    /// "18:49", "18:49:07", "6:49 PM".
    static func time(_ date: Date, in tz: TimeZone, use24h: Bool, seconds: Bool = false) -> String {
        let p = parts(date, in: tz, use24h: use24h)
        return p.main + (seconds ? ":" + p.seconds : "") + (p.suffix.map { " " + $0 } ?? "")
    }

    /// The pieces the big hero clock draws in different sizes.
    static func parts(_ date: Date, in tz: TimeZone, use24h: Bool) -> (main: String, seconds: String, suffix: String?) {
        let main = formatter(use24h ? "HH:mm" : "h:mm", tz).string(from: date)
        let seconds = formatter("ss", tz).string(from: date)
        let suffix = use24h ? nil : formatter("a", tz).string(from: date)
        return (main, seconds, suffix)
    }

    /// "Thu 17 Dec" in the user's own date order.
    static func date(_ date: Date, in tz: TimeZone) -> String {
        formatter("EEE d MMM", tz, template: true).string(from: date)
    }

    /// "Same time", "+8 h", "−5 h 30 m".
    static func offset(_ seconds: Int) -> String {
        guard seconds != 0 else { return "Same time" }
        let sign = seconds > 0 ? "+" : "−"
        let m = abs(seconds) / 60
        let h = m / 60, rest = m % 60
        if rest == 0 { return "\(sign)\(h) h" }
        if h == 0 { return "\(sign)\(rest) m" }
        return "\(sign)\(h) h \(rest) m"
    }

    static func day(_ shift: Int) -> String {
        switch shift {
        case 0: "Today"
        case 1: "Tomorrow"
        case -1: "Yesterday"
        default: shift > 0 ? "+\(shift) days" : "\(shift) days"
        }
    }

    /// The plan slider's label: "+3 h 15 m from now".
    static func shift(minutes: Int) -> String {
        guard minutes != 0 else { return "Now" }
        return offset(minutes * 60) + (minutes > 0 ? " from now" : " ago")
    }

    /// "UTC+9", "UTC−3", "UTC+5:30".
    static func utc(_ tz: TimeZone, at date: Date) -> String {
        let s = tz.secondsFromGMT(for: date)
        guard s != 0 else { return "UTC" }
        let sign = s > 0 ? "+" : "−"
        let m = abs(s) / 60
        return m % 60 == 0 ? "UTC\(sign)\(m / 60)" : String(format: "UTC%@%d:%02d", sign, m / 60, m % 60)
    }
}
