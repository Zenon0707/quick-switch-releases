import SwiftUI
import UIKit

struct TileEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var tile: AppDestination
    @State private var directory = CachedAppURLDirectory.cached
    let save: (AppDestination) -> Void

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $tile.name)
                    .onChange(of: tile.name) { _, _ in
                        tile.applyNameSuggestion(directory: directory)
                    }
                TextField("URL scheme", text: Binding(
                    get: { tile.url },
                    set: {
                        tile.url = $0
                        tile.usesSuggestedURL = false
                        tile.isUnverifiedURLCandidate = false
                    }
                ))
                    .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                if URL(string: tile.url.trimmingCharacters(in: .whitespacesAndNewlines))?.scheme == nil {
                    Text("App URL, e.g. spotify://.")
                        .font(.footnote).foregroundStyle(.secondary)
                } else if tile.isUnverifiedURLCandidate || !AppURLSuggestion.recognizes(url: tile.url, directory: directory) {
                    Label("Unrecognised or unverified URL", systemImage: "exclamationmark.triangle")
                        .font(.footnote).foregroundStyle(.orange)
                }
                Section("Appearance") {
                    ColorPicker("Shortcut colour", selection: cardColor, supportsOpacity: false)
                    if tile.cardRGB != nil {
                        Button("Automatic colour") { tile.cardRGB = nil }
                    }
                }
                NavigationLink {
                    List {
                        ForEach(LauncherIcon.allCases, id: \.self) { option in
                            Button {
                                tile.symbol = option.rawValue
                                tile.usesExplicitAppIcon = true
                                tile.usesSuggestedAppIcon = false
                            } label: {
                                HStack {
                                    Label(LocalizedStringKey(option.title), systemImage: option.rawValue)
                                    Spacer()
                                    if tile.displaySymbol == option.rawValue { Image(systemName: "checkmark") }
                                }
                            }
                            .accessibilityAddTraits(tile.displaySymbol == option.rawValue ? .isSelected : [])
                        }
                    }
                    .navigationTitle("Edit icon")
                } label: {
                    Label("Icon", systemImage: tile.displaySymbol)
                }
            }
            .task {
                if let refreshed = await CachedAppURLDirectory.refreshIfNeeded() {
                    directory = refreshed
                    // Only revise an untouched automatic candidate.
                    if tile.usesSuggestedURL && tile.isUnverifiedURLCandidate {
                        tile.applyNameSuggestion(directory: directory)
                    }
                }
            }
            .navigationTitle("Edit app")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        tile.name = tile.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        tile.url = tile.url.trimmingCharacters(in: .whitespacesAndNewlines)
                        save(tile)
                        dismiss()
                    }
                    .disabled(tile.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                              URL(string: tile.url.trimmingCharacters(in: .whitespacesAndNewlines))?.scheme == nil)
                }
            }
        }
    }

    private var cardColor: Binding<Color> {
        Binding(get: { Color(hex: UInt(tile.effectiveCardRGB)) }, set: { color in
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            guard UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return }
            func byte(_ value: CGFloat) -> Int { Int((min(1, max(0, value)) * 255).rounded()) }
            tile.cardRGB = (byte(red) << 16) | (byte(green) << 8) | byte(blue)
        })
    }

}

struct ReorderTiles: View {
    @Environment(\.dismiss) private var dismiss
    @State var grid: LauncherGrid
    let save: (LauncherGrid) -> Void

    var body: some View {
        NavigationStack {
            List {
                ForEach(grid.occupied) { tile in
                    Label(tile.name, systemImage: tile.displaySymbol)
                }
                .onMove { source, destination in
                    var items = grid.occupied
                    items.move(fromOffsets: source, toOffset: destination)
                    grid = LauncherGrid(slots: items.map(Optional.some))
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Rearrange apps")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(grid); dismiss() }
                }
            }
        }
    }
}

struct PrimaryButtonEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showingCameraHelp = false
    @State var title: String
    @State var method: String
    @State var url: String
    let save: (String, String, String) -> Void

    var body: some View {
        NavigationStack {
            Form {
                TextField("Label (defaults to Camera)", text: $title)
                Picker("Method", selection: $method) {
                    Text("Direct Camera").tag("direct")
                    Text("Shortcut or URL").tag("shortcut")
                }
                if method == "shortcut" {
                    TextField("URL (optional)", text: $url)
                        .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    Text("Leave the URL blank to run the Quick Switch Camera Shortcut.")
                        .font(.footnote).foregroundStyle(.secondary)
                    Button("Set up Camera Shortcut") { showingCameraHelp = true }
                }
            }
            .navigationTitle("Edit primary button")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save(title.trimmingCharacters(in: .whitespacesAndNewlines),
                             method,
                             url.trimmingCharacters(in: .whitespacesAndNewlines))
                        dismiss()
                    }
                }
            }
        }
        .alert("Set up Camera", isPresented: $showingCameraHelp) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("In Shortcuts, create a shortcut named Quick Switch Camera. Add the Open App action and choose Camera. Leave the URL field blank to use it, or enter your own URL.")
        }
    }
}

@MainActor
private enum CachedAppURLDirectory {
    private static let cacheKey = "communityURLDirectoryV1"
    private static let attemptKey = "communityURLDirectoryLastAttemptV1"
    static var cached: [String: String] {
        UserDefaults.standard.dictionary(forKey: cacheKey) as? [String: String] ?? [:]
    }

    static func refreshIfNeeded() async -> [String: String]? {
        let defaults = UserDefaults.standard
        let now = Date()
        let cooldown: TimeInterval = cached.isEmpty ? 1800 : 86400
        if let last = defaults.object(forKey: attemptKey) as? Date,
           now.timeIntervalSince(last) < cooldown { return nil }
        defaults.set(now, forKey: attemptKey)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.allowsCellularAccess = false
        configuration.allowsExpensiveNetworkAccess = false
        configuration.allowsConstrainedNetworkAccess = false
        configuration.waitsForConnectivity = false
        configuration.timeoutIntervalForRequest = 2
        configuration.timeoutIntervalForResource = 4
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }
        do {
            let url = URL(string: "https://raw.githubusercontent.com/bhagyas/app-urls/master/README.adoc")!
            let (data, response) = try await session.data(from: url)
            guard !Task.isCancelled, let http = response as? HTTPURLResponse, http.statusCode == 200,
                  response.url?.host == "raw.githubusercontent.com", data.count <= 512_000,
                  let source = String(data: data, encoding: .utf8) else { return nil }
            let directory = CommunityURLDirectory.parse(source)
            guard directory.count >= 10 else { return nil }
            defaults.set(directory, forKey: cacheKey)
            return directory
        } catch { return nil }
    }
}
