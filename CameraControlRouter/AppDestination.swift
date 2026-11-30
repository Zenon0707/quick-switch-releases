import Foundation

/// A launcher tile and its persisted URL destination.
struct AppDestination: Identifiable, Codable {
    var id = UUID()
    var name: String
    var symbol: String
    var url: String
    /// Explicit colour override. Nil uses the recognised scheme or stable random palette.
    var cardRGB: Int?
    /// `app.fill` is the historical automatic-icon sentinel. This flag lets a
    /// user explicitly choose that same symbol without triggering suggestions.
    var usesExplicitAppIcon = false
    /// True only for a URL auto-filled by the editor. Persisting this marker
    /// lets a later rename update our suggestion without touching manual URLs.
    var usesSuggestedURL = false
    /// The current suggestion was generated from an unknown app name and has
    /// no verified provider documentation.
    var isUnverifiedURLCandidate = false
    /// Existing non-default symbols are treated as explicit for compatibility.
    var usesSuggestedAppIcon = false

    init(id: UUID = UUID(), name: String, symbol: String, url: String,
         cardRGB: Int? = nil,
         usesExplicitAppIcon: Bool = false, usesSuggestedURL: Bool = false,
         isUnverifiedURLCandidate: Bool = false,
         usesSuggestedAppIcon: Bool = false) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.url = url
        self.cardRGB = cardRGB
        self.usesExplicitAppIcon = usesExplicitAppIcon
        self.usesSuggestedURL = usesSuggestedURL
        self.isUnverifiedURLCandidate = isUnverifiedURLCandidate
        self.usesSuggestedAppIcon = usesSuggestedAppIcon
    }

    var displaySymbol: String {
        guard symbol == "app.fill", !usesExplicitAppIcon else { return symbol }
        return AppURLSuggestion.matching(name: name)?.symbol ??
            AppURLSuggestion.matching(url: url)?.symbol ?? symbol
    }

    var effectiveCardRGB: Int {
        cardRGB ?? Self.brandCardRGB(for: url) ?? Self.randomCardRGB(for: id)
    }

    // A handful of recognisable launch schemes; all other apps get random colours.
    static func brandCardRGB(for url: String) -> Int? {
        guard let scheme = URL(string: url.trimmingCharacters(in: .whitespacesAndNewlines))?.scheme?.lowercased() else { return nil }
        switch scheme {
        case "sms", "imessage": return 0x007AFF
        case "spotify": return 0x1DB954
        case "discord": return 0x5865F2
        case "instagram": return 0xD84262
        case "twitter", "x": return 0x48484A
        case "snapchat": return 0xFFEC00
        default: return nil
        }
    }

    // A random UUID selects a colour independently of the app name.
    // A legacy tile's UUID makes the choice stable across launches and renames.
    static let cardColours: [Int] = [
        0xBB443E, 0xC27625, 0xB59A1D, 0x36834C, 0x118A83,
        0x317DBD, 0x505CC6, 0x7851B7, 0xAA438D, 0xB64D69,
        0x7B6C9A, 0x8D7965, 0x626D80, 0x427D94, 0x638B3D, 0xA96145
    ]

    static func randomCardRGB(for id: UUID) -> Int {
        let hash = id.uuidString.utf8.reduce(UInt32(2_166_136_261)) {
            ($0 ^ UInt32($1)) &* 16_777_619
        }
        return cardColours[Int(hash % UInt32(cardColours.count))]
    }

    static let defaults = [
        Self(id: UUID(uuidString: "83695E1C-4A58-49B6-9E13-000000000001")!, name: "Shortcuts", symbol: "wand.and.stars", url: "shortcuts://"),
        Self(id: UUID(uuidString: "83695E1C-4A58-49B6-9E13-000000000002")!, name: "Magnifier", symbol: "plus.magnifyingglass", url: "magnifier://"),
        Self(id: UUID(uuidString: "83695E1C-4A58-49B6-9E13-000000000003")!, name: "Maps", symbol: "map.fill", url: "maps://"),
        Self(id: UUID(uuidString: "83695E1C-4A58-49B6-9E13-000000000004")!, name: "Music", symbol: "music.note", url: "music://")]

    static var defaultsJSON: String { encode(defaults) }
    static func encode(_ destinations: [Self]) -> String {
        guard let data = try? JSONEncoder().encode(destinations) else { return "[]" }
        return String(decoding: data, as: UTF8.self)
    }

    static func decode(_ json: String) -> [Self] {
        (try? JSONDecoder().decode([Self].self, from: Data(json.utf8))) ?? defaults
    }

    /// Decodes both the old compact roster and the former fixed-slot grid.
    /// Empty slots are compacted in their existing order for the flowing grid.
    static func decodeGrid(_ json: String) -> LauncherGrid {
        guard let data = json.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([Self?].self, from: data) else {
            return LauncherGrid(slots: defaults.map(Optional.some))
        }
        return LauncherGrid(slots: decoded)
    }

    static func encodeGrid(_ grid: LauncherGrid) -> String {
        guard let data = try? JSONEncoder().encode(grid.occupied) else { return "[]" }
        return String(decoding: data, as: UTF8.self)
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, symbol, url, cardRGB, cardColourOverrideV2, usesExplicitAppIcon, usesSuggestedURL,
             isUnverifiedURLCandidate, usesSuggestedAppIcon
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try values.decode(String.self, forKey: .name)
        symbol = try values.decode(String.self, forKey: .symbol)
        url = try values.decode(String.self, forKey: .url)
        let storedColour = try values.decodeIfPresent(Int.self, forKey: .cardRGB)
        let isExplicit = try values.decodeIfPresent(Bool.self, forKey: .cardColourOverrideV2)
        // Previous version persisted its automatic UUID colour. Recover auto
        // mode for those entries while retaining distinct user-set colours.
        cardRGB = (isExplicit == false || (isExplicit == nil && storedColour == Self.randomCardRGB(for: id))) ? nil : storedColour
        // Missing means an older saved tile; keep its former automatic behavior.
        usesExplicitAppIcon = try values.decodeIfPresent(Bool.self, forKey: .usesExplicitAppIcon) ?? false
        // Older releases have no auto-suggestion marker, so their saved URL
        // and selected symbol are conservatively treated as user-owned.
        usesSuggestedURL = try values.decodeIfPresent(Bool.self, forKey: .usesSuggestedURL) ?? false
        isUnverifiedURLCandidate = try values.decodeIfPresent(Bool.self, forKey: .isUnverifiedURLCandidate) ?? false
        usesSuggestedAppIcon = try values.decodeIfPresent(Bool.self, forKey: .usesSuggestedAppIcon) ?? false
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(name, forKey: .name)
        try values.encode(symbol, forKey: .symbol)
        try values.encode(url, forKey: .url)
        try values.encodeIfPresent(cardRGB, forKey: .cardRGB)
        try values.encode(cardRGB != nil, forKey: .cardColourOverrideV2)
        try values.encode(usesExplicitAppIcon, forKey: .usesExplicitAppIcon)
        try values.encode(usesSuggestedURL, forKey: .usesSuggestedURL)
        try values.encode(isUnverifiedURLCandidate, forKey: .isUnverifiedURLCandidate)
        try values.encode(usesSuggestedAppIcon, forKey: .usesSuggestedAppIcon)
    }

    mutating func applyNameSuggestion(directory: [String: String] = [:]) {
        let knownSuggestion = AppURLSuggestion.matching(name: name)
        let candidateURL = knownSuggestion?.url ?? directory[AppURLSuggestion.normalize(name)] ?? AppURLSuggestion.candidateURL(for: name)
        if url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || usesSuggestedURL {
            if let candidateURL {
                url = candidateURL
                usesSuggestedURL = true
                isUnverifiedURLCandidate = knownSuggestion == nil
            } else {
                url = ""
                usesSuggestedURL = false
                isUnverifiedURLCandidate = false
            }
        }
        guard let suggestion = knownSuggestion else {
            if let urlSuggestion = AppURLSuggestion.matching(url: url),
               !usesExplicitAppIcon && (symbol == "app.fill" || usesSuggestedAppIcon) {
                symbol = urlSuggestion.symbol
                usesSuggestedAppIcon = true
            } else if usesSuggestedAppIcon {
                symbol = "app.fill"
                usesSuggestedAppIcon = false
            }
            return
        }
        if url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || usesSuggestedURL {
            url = suggestion.url
            usesSuggestedURL = true
            isUnverifiedURLCandidate = false
        }
        if !usesExplicitAppIcon && (symbol == "app.fill" || usesSuggestedAppIcon) {
            symbol = suggestion.symbol
            usesSuggestedAppIcon = true
        }
    }

}

/// A compact destination list, rendered as a responsive grid.
struct LauncherGrid {
    private(set) var items: [AppDestination]

    init(slots: [AppDestination?]) {
        items = slots.compactMap { $0 }
    }

    /// Kept as an optional-shaped view for decoding and editor compatibility.
    /// The new grid stores only real destinations; rows grow with the roster.
    var slots: [AppDestination?] { items.map { Optional.some($0) } }

    subscript(position: Int) -> AppDestination? {
        get { items.indices.contains(position) ? items[position] : nil }
        set { set(newValue, at: position) }
    }

    var occupied: [AppDestination] { items }

    mutating func set(_ destination: AppDestination?, at position: Int) {
        guard position >= 0 && position <= items.count else { return }
        if let destination {
            if position == items.count { items.append(destination) }
            else { items[position] = destination }
        } else if items.indices.contains(position) {
            items.remove(at: position)
        }
    }

    mutating func remove(at position: Int) {
        guard items.indices.contains(position) else { return }
        items.remove(at: position)
    }

    /// Swap destinations while preserving their compact visual order.
    mutating func swap(_ first: Int, _ second: Int) {
        guard items.indices.contains(first), items.indices.contains(second), first != second else { return }
        items.swapAt(first, second)
    }
}

/// Shared icon registry: both automatic suggestions and the editor use these
/// native SF Symbols. Keep the persisted raw values compatible with old tiles.
enum LauncherIcon: String, CaseIterable {
    case app = "app.fill"
    case music = "music.note"
    case playlist = "music.note.list"
    case play = "play.fill"
    case headphones
    case waveform
    case bolt = "bolt.fill"
    case community = "bubble.left.and.bubble.right.fill"
    case messages = "message.fill"
    case phone = "phone.fill"
    case camera = "camera.fill"
    case cameraOutline = "camera"
    case aperture = "camera.aperture"
    case cross = "xmark"
    case photo = "photo.fill"
    case photoLibrary = "photo.stack.fill"
    case map = "map.fill"
    case globe
    case browser = "safari.fill"
    case video = "video.fill"
    case games = "gamecontroller.fill"
    case books = "book.fill"
    case shopping = "cart.fill"
    case heart = "heart.fill"
    case star = "star.fill"
    case shortcut = "wand.and.stars"
    case magnifier = "plus.magnifyingglass"

    var title: String {
        switch self {
        case .app: "App"
        case .music: "Music"
        case .playlist: "Playlist"
        case .play: "Play"
        case .headphones: "Headphones"
        case .waveform: "Audio waveform"
        case .bolt: "Bolt"
        case .community: "Community"
        case .messages: "Messages"
        case .phone: "Phone"
        case .camera: "Camera"
        case .cameraOutline: "Camera outline"
        case .aperture: "Aperture"
        case .cross: "X mark"
        case .photo: "Photo"
        case .photoLibrary: "Photo library"
        case .map: "Map"
        case .globe: "Globe"
        case .browser: "Browser"
        case .video: "Video"
        case .games: "Games"
        case .books: "Books"
        case .shopping: "Shopping"
        case .heart: "Heart"
        case .star: "Star"
        case .shortcut: "Shortcut"
        case .magnifier: "Magnifier"
        }
    }
}

struct AppURLSuggestion {
    let url: String
    let symbol: String

    private static let catalogue: [(aliases: Set<String>, scheme: String, url: String, icon: LauncherIcon)] = [
        (["instagram", "instagramapp", "ig", "insta"], "instagram", "instagram://", .aperture),
        (["snapchat", "snapchatapp", "snap"], "snapchat", "snapchat://", .cameraOutline),
        (["spotify", "spotifyapp"], "spotify", "spotify://", .waveform),
        (["discord", "discordapp"], "discord", "discord://", .community),
        (["x", "twitter", "xtwitter", "twitterx", "xformerlytwitter"], "twitter", "twitter://", .cross),
        (["messages", "message", "meldinger"], "sms", "sms:", .messages),
        (["maps", "applemaps"], "maps", "maps://", .map),
        (["music", "applemusic"], "music", "music://", .music)
    ]

    static func matching(name: String) -> Self? {
        let normalized = normalize(name)
        guard let item = catalogue.first(where: { $0.aliases.contains(normalized) }) else { return nil }
        return Self(url: item.url, symbol: item.icon.rawValue)
    }

    /// A known existing URI can identify an icon even when the app name is
    /// unfamiliar. It never changes that URL or invents a scheme for unknowns.
    static func matching(url: String) -> Self? {
        guard let scheme = URL(string: url.trimmingCharacters(in: .whitespacesAndNewlines))?.scheme else {
            return nil
        }
        guard let item = catalogue.first(where: { $0.scheme == scheme.lowercased() }) else { return nil }
        return Self(url: item.url, symbol: item.icon.rawValue)
    }

    /// Recognition is a local catalogue check, not a promise of installation
    /// or a live probe of the destination app.
    static func recognizes(url raw: String, directory: [String: String] = [:]) -> Bool {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), let scheme = url.scheme?.lowercased() else { return false }
        if scheme == "https" || scheme == "http" { return url.host?.isEmpty == false }
        if ["shortcuts", "magnifier", "mailto", "sms", "tel", "facetime", "comgooglemaps", "waze"].contains(scheme) { return true }
        if matching(url: trimmed) != nil { return true }
        return directory.values.contains { URL(string: $0)?.scheme?.lowercased() == scheme }
    }

    /// Makes an editable, explicitly unverified fallback from an unknown app
    /// name. This only populates the editor; callers never launch this candidate.
    static func candidateURL(for name: String) -> String? {
        let normalized = normalize(name)
        var asciiName = String(normalized.filter { character in
            character.isASCII && (character.isLetter || character.isNumber)
        }.prefix(48))
        guard !asciiName.isEmpty else { return nil }
        if let first = asciiName.first, first.isNumber { asciiName = "app" + asciiName }
        return "\(asciiName)://"
    }

    static func normalize(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .filter { $0.isLetter || $0.isNumber }
    }

    /// Suggest a destination only for a blank URL and preserve a selected icon.
    static func applying(to destination: AppDestination) -> AppDestination {
        var result = destination
        result.applyNameSuggestion()
        return result
    }
}

/// The community catalogue is advisory, never executable content. Only exact
/// app names and bare scheme:// values are accepted; conflicting rows are omitted.
enum CommunityURLDirectory {
    static func parse(_ source: String) -> [String: String] {
        var result: [String: String] = [:]
        var conflicts = Set<String>()
        var active = false
        var cells: [String] = []
        func flush() {
            defer { cells.removeAll(keepingCapacity: true) }
            guard active, cells.count >= 2 else { return }
            let name = cells[0].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.contains("("), name != "Application/Service" else { return }
            let parts = cells[1].components(separatedBy: "`")
            let schemes = parts.enumerated().compactMap { index, value -> String? in
                guard index % 2 == 1,
                      value.range(of: #"^[A-Za-z][A-Za-z0-9+.-]*://$"#, options: .regularExpression) != nil,
                      let scheme = URL(string: value)?.scheme?.lowercased(),
                      !["http", "https", "file", "data", "javascript", "ftp", "tel", "facetime", "sms", "mailto"].contains(scheme)
                else { return nil }
                return value
            }
            guard let url = schemes.first else { return }
            let key = AppURLSuggestion.normalize(name)
            guard !key.isEmpty else { return }
            if let existing = result[key], existing != url { conflicts.insert(key) }
            else { result[key] = url }
        }
        for raw in source.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.hasPrefix("== ") {
                flush()
                active = line == "== Apple Services" || line == "== Third-Party Apps & Services"
            } else if line == "|===" || line.isEmpty {
                flush()
            } else if active && line.hasPrefix("|") {
                cells.append(String(line.dropFirst()))
                if cells.count == 3 { flush() }
            }
        }
        flush()
        for key in conflicts { result.removeValue(forKey: key) }
        return result
    }
}
