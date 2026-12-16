import Foundation

/// A place you can search for when adding a clock.
struct Place: Identifiable, Hashable {
    let name: String
    let country: String
    let flag: String
    let timeZoneID: String
    var id: String { name + "|" + timeZoneID }
    var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }
}

enum Places {
    /// Name | country | ISO country code (for the flag) | time zone.
    private static let table = """
    Amsterdam|Netherlands|NL|Europe/Amsterdam
    Rotterdam|Netherlands|NL|Europe/Amsterdam
    Utrecht|Netherlands|NL|Europe/Amsterdam
    London|United Kingdom|GB|Europe/London
    Edinburgh|United Kingdom|GB|Europe/London
    Dublin|Ireland|IE|Europe/Dublin
    Lisbon|Portugal|PT|Europe/Lisbon
    Porto|Portugal|PT|Europe/Lisbon
    Madrid|Spain|ES|Europe/Madrid
    Barcelona|Spain|ES|Europe/Madrid
    Paris|France|FR|Europe/Paris
    Brussels|Belgium|BE|Europe/Brussels
    Luxembourg|Luxembourg|LU|Europe/Luxembourg
    Berlin|Germany|DE|Europe/Berlin
    Munich|Germany|DE|Europe/Berlin
    Hamburg|Germany|DE|Europe/Berlin
    Zurich|Switzerland|CH|Europe/Zurich
    Geneva|Switzerland|CH|Europe/Zurich
    Vienna|Austria|AT|Europe/Vienna
    Rome|Italy|IT|Europe/Rome
    Milan|Italy|IT|Europe/Rome
    Copenhagen|Denmark|DK|Europe/Copenhagen
    Oslo|Norway|NO|Europe/Oslo
    Stockholm|Sweden|SE|Europe/Stockholm
    Helsinki|Finland|FI|Europe/Helsinki
    Reykjavik|Iceland|IS|Atlantic/Reykjavik
    Warsaw|Poland|PL|Europe/Warsaw
    Prague|Czechia|CZ|Europe/Prague
    Budapest|Hungary|HU|Europe/Budapest
    Athens|Greece|GR|Europe/Athens
    Bucharest|Romania|RO|Europe/Bucharest
    Sofia|Bulgaria|BG|Europe/Sofia
    Kyiv|Ukraine|UA|Europe/Kyiv
    Istanbul|Türkiye|TR|Europe/Istanbul
    Moscow|Russia|RU|Europe/Moscow
    Tel Aviv|Israel|IL|Asia/Jerusalem
    Cairo|Egypt|EG|Africa/Cairo
    Dubai|United Arab Emirates|AE|Asia/Dubai
    Abu Dhabi|United Arab Emirates|AE|Asia/Dubai
    Doha|Qatar|QA|Asia/Qatar
    Riyadh|Saudi Arabia|SA|Asia/Riyadh
    Tehran|Iran|IR|Asia/Tehran
    Karachi|Pakistan|PK|Asia/Karachi
    Mumbai|India|IN|Asia/Kolkata
    Delhi|India|IN|Asia/Kolkata
    Bangalore|India|IN|Asia/Kolkata
    Kathmandu|Nepal|NP|Asia/Kathmandu
    Dhaka|Bangladesh|BD|Asia/Dhaka
    Bangkok|Thailand|TH|Asia/Bangkok
    Hanoi|Vietnam|VN|Asia/Ho_Chi_Minh
    Ho Chi Minh City|Vietnam|VN|Asia/Ho_Chi_Minh
    Jakarta|Indonesia|ID|Asia/Jakarta
    Bali|Indonesia|ID|Asia/Makassar
    Kuala Lumpur|Malaysia|MY|Asia/Kuala_Lumpur
    Singapore|Singapore|SG|Asia/Singapore
    Manila|Philippines|PH|Asia/Manila
    Hong Kong|Hong Kong|HK|Asia/Hong_Kong
    Taipei|Taiwan|TW|Asia/Taipei
    Shanghai|China|CN|Asia/Shanghai
    Beijing|China|CN|Asia/Shanghai
    Shenzhen|China|CN|Asia/Shanghai
    Seoul|South Korea|KR|Asia/Seoul
    Tokyo|Japan|JP|Asia/Tokyo
    Osaka|Japan|JP|Asia/Tokyo
    Kyoto|Japan|JP|Asia/Tokyo
    Fukuoka|Japan|JP|Asia/Tokyo
    Sapporo|Japan|JP|Asia/Tokyo
    Perth|Australia|AU|Australia/Perth
    Adelaide|Australia|AU|Australia/Adelaide
    Brisbane|Australia|AU|Australia/Brisbane
    Sydney|Australia|AU|Australia/Sydney
    Melbourne|Australia|AU|Australia/Melbourne
    Auckland|New Zealand|NZ|Pacific/Auckland
    Honolulu|United States|US|Pacific/Honolulu
    Anchorage|United States|US|America/Anchorage
    Vancouver|Canada|CA|America/Vancouver
    San Francisco|United States|US|America/Los_Angeles
    Los Angeles|United States|US|America/Los_Angeles
    Seattle|United States|US|America/Los_Angeles
    Denver|United States|US|America/Denver
    Phoenix|United States|US|America/Phoenix
    Mexico City|Mexico|MX|America/Mexico_City
    Chicago|United States|US|America/Chicago
    Austin|United States|US|America/Chicago
    Toronto|Canada|CA|America/Toronto
    Montreal|Canada|CA|America/Toronto
    New York|United States|US|America/New_York
    Boston|United States|US|America/New_York
    Miami|United States|US|America/New_York
    Washington DC|United States|US|America/New_York
    Havana|Cuba|CU|America/Havana
    Bogotá|Colombia|CO|America/Bogota
    Lima|Peru|PE|America/Lima
    Caracas|Venezuela|VE|America/Caracas
    Santiago|Chile|CL|America/Santiago
    Buenos Aires|Argentina|AR|America/Argentina/Buenos_Aires
    Montevideo|Uruguay|UY|America/Montevideo
    São Paulo|Brazil|BR|America/Sao_Paulo
    Rio de Janeiro|Brazil|BR|America/Sao_Paulo
    Brasília|Brazil|BR|America/Sao_Paulo
    Belo Horizonte|Brazil|BR|America/Sao_Paulo
    Salvador|Brazil|BR|America/Bahia
    Recife|Brazil|BR|America/Recife
    Fortaleza|Brazil|BR|America/Fortaleza
    Manaus|Brazil|BR|America/Manaus
    Paramaribo|Suriname|SR|America/Paramaribo
    Willemstad|Curaçao|CW|America/Curacao
    Lagos|Nigeria|NG|Africa/Lagos
    Accra|Ghana|GH|Africa/Accra
    Casablanca|Morocco|MA|Africa/Casablanca
    Nairobi|Kenya|KE|Africa/Nairobi
    Addis Ababa|Ethiopia|ET|Africa/Addis_Ababa
    Johannesburg|South Africa|ZA|Africa/Johannesburg
    Cape Town|South Africa|ZA|Africa/Johannesburg
    Luanda|Angola|AO|Africa/Luanda
    Maputo|Mozambique|MZ|Africa/Maputo
    """

    static let all: [Place] = {
        var list = table.split(separator: "\n").compactMap { line -> Place? in
            let f = line.trimmingCharacters(in: .whitespaces).split(separator: "|").map(String.init)
            guard f.count == 4, TimeZone(identifier: f[3]) != nil else { return nil }
            return Place(name: f[0], country: f[1], flag: flag(f[2]), timeZoneID: f[3])
        }
        list.append(Place(name: "UTC", country: "Coordinated Universal Time", flag: "🌐", timeZoneID: "UTC"))
        // Every other zone macOS knows, so nothing is ever out of reach.
        let covered = Set(list.map(\.timeZoneID))
        for id in TimeZone.knownTimeZoneIdentifiers where !covered.contains(id) && id.contains("/") {
            let parts = id.split(separator: "/")
            list.append(Place(name: cityName(id), country: String(parts[0]), flag: "🌐", timeZoneID: id))
        }
        return list
    }()

    static let popular = ["Tokyo", "New York", "London", "São Paulo", "Amsterdam", "Los Angeles", "Singapore", "Sydney"]
        .compactMap { name in all.first { $0.name == name } }

    /// Matches names, countries, zone identifiers and abbreviations like JST or CET.
    static func search(_ query: String, at date: Date = .now) -> [Place] {
        let q = fold(query.trimmingCharacters(in: .whitespaces))
        guard !q.isEmpty else { return popular }
        // Abbreviations like JST or CET: macOS knows one zone for each, and every place on that zone's clock matches.
        let abbreviated = TimeZone.abbreviationDictionary[query.trimmingCharacters(in: .whitespaces).uppercased()]
            .flatMap(TimeZone.init(identifier:))
        let scored: [(Place, Int)] = all.compactMap { p -> (Place, Int)? in
            let name = fold(p.name)
            if name.hasPrefix(q) { return (p, 0) }
            if let abbreviated, p.timeZoneID == abbreviated.identifier { return (p, 0) }
            if name.contains(q) { return (p, 1) }
            if fold(p.country).hasPrefix(q) { return (p, 2) }
            if let abbreviated, p.timeZone.secondsFromGMT(for: date) == abbreviated.secondsFromGMT(for: date) { return (p, 2) }
            if fold(p.timeZoneID).contains(q.replacingOccurrences(of: " ", with: "_")) { return (p, 3) }
            if fold(p.country).contains(q) { return (p, 4) }
            return nil
        }
        // Best match first; ties keep the list order, which puts big cities and hand-picked ones first.
        return scored.enumerated().sorted { a, b in
            a.element.1 != b.element.1 ? a.element.1 < b.element.1 : a.offset < b.offset
        }.prefix(60).map(\.element.0)
    }

    /// The best place for a time zone, used for the Mac's own zone on first launch.
    static func place(for tz: TimeZone) -> Place {
        all.first { $0.timeZoneID == tz.identifier }
            ?? Place(name: cityName(tz.identifier), country: "", flag: "📍", timeZoneID: tz.identifier)
    }

    static func cityName(_ id: String) -> String {
        (id.split(separator: "/").last.map(String.init) ?? id).replacingOccurrences(of: "_", with: " ")
    }

    static func flag(_ code: String) -> String {
        let base: UInt32 = 0x1F1E6 - 65
        return String(String.UnicodeScalarView(code.uppercased().unicodeScalars.compactMap { UnicodeScalar(base + $0.value) }))
    }

    private static func fold(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
    }
}
