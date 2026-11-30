import SwiftUI
import UIKit
import AVKit

struct ContentView: View {
    var onboardingPresented = false
    @Environment(LaunchProbe.self) private var probe
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("launcherGridColumns") private var launcherGridColumns = 0
    @AppStorage("experimentalHardwareNavigation") private var hardwareEnabled = false
    @State private var hardware = HardwareNavigationState()
    @State private var hardwareSuspended = false
    // Versioned key lets a rollback continue reading the untouched legacy roster.
    @State private var savedGrid = ContentView.initialGrid
    @State private var showingSettings = false
    @State private var pendingOnboardingAdd = false
    @State private var guidingFirstApp = false
    @State private var savedFirstAppDuringGuide = false
    @State private var showingFirstAppCompletion = false
    @State private var editingTile: AppDestination?
    @State private var editingPosition: Int?
    @State private var showingReorder = false
    @State private var editingPrimary = false
    @AppStorage("primaryButtonURL") private var primaryButtonURL = ""
    @AppStorage("cameraLaunchMethod") private var cameraLaunchMethod = "direct"
    @State private var primaryError: String?
    @AppStorage("iconRGB") private var iconRGB = 0x4E3CE6
    @AppStorage("tileRGB") private var tileRGB = 0xCAB2FC
    @AppStorage("primaryButtonTitle") private var primaryButtonTitle = ""

    private var launcherGridModel: LauncherGrid {
        savedGrid
    }
    private var palette: LauncherPalette {
        LauncherPalette(system: true, backgroundRGB: 0x0F0D1F,
                        tileRGB: tileRGB, accentRGB: iconRGB, dark: colorScheme == .dark)
    }
    private var hardwareAvailable: Bool {
        CameraControlAvailability.current != .unavailable && hardwareEnabled && !hardwareSuspended && scenePhase == .active && !onboardingPresented &&
        !showingSettings && editingTile == nil && !showingReorder &&
        !editingPrimary && !guidingFirstApp && primaryError == nil &&
        !showingFirstAppCompletion
    }
    private var hardwareTitles: [String] {
        [actionTitle] + launcherGridModel.occupied.map(\.name)
    }
    private var displayedHardwareSelection: Int? {
        #if DEBUG && targetEnvironment(simulator)
        if let value = ProcessInfo.processInfo.environment["QUICK_SWITCH_HARDWARE_SELECTION"],
           let index = Int(value), hardwareTitles.indices.contains(index) {
            return index
        }
        #endif
        return hardwareAvailable ? hardware.selectedIndex : nil
    }
    private func isHardwareSelected(_ destination: AppDestination) -> Bool {
        guard let index = displayedHardwareSelection, index > 0 else { return false }
        return launcherGridModel.occupied.indices.contains(index - 1) &&
            launcherGridModel.occupied[index - 1].id == destination.id
    }
    private var actionTitle: String {
        let title = primaryButtonTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return title.isEmpty ? String(localized: "Camera") : title
    }

    private static var initialGrid: LauncherGrid {
        #if DEBUG && targetEnvironment(simulator)
        if let fixture = ProcessInfo.processInfo.environment["QUICK_SWITCH_FIXTURE"] {
            return AppDestination.decodeGrid(fixture)
        }
        #endif
        let defaults = UserDefaults.standard
        let saved = defaults.string(forKey: "configuredGridV1")
            .flatMap { $0.isEmpty ? nil : $0 } ?? defaults.string(forKey: "configuredApps")
        return saved.map(AppDestination.decodeGrid) ??
            LauncherGrid(slots: AppDestination.defaults.map(Optional.some))
    }

    private func newTile() -> AppDestination {
        AppDestination(name: "", symbol: "app.fill", url: "")
    }

    private func edit(position: Int) {
        guard position >= 0 && position <= launcherGridModel.occupied.count else { return }
        editingPosition = position
        editingTile = launcherGridModel[position] ?? newTile()
    }

    private func saveGrid(_ grid: LauncherGrid) {
        savedGrid = grid
        #if DEBUG && targetEnvironment(simulator)
        guard ProcessInfo.processInfo.environment["QUICK_SWITCH_FIXTURE"] == nil else { return }
        #endif
        UserDefaults.standard.set(AppDestination.encodeGrid(grid), forKey: "configuredGridV1")
    }

    private func moveTile(from position: Int, by offset: Int) {
        let target = position + offset
        guard launcherGridModel.occupied.indices.contains(target) else { return }
        var updated = launcherGridModel
        updated.swap(position, target)
        saveGrid(updated)
    }

    var body: some View {
        NavigationStack {
            launcherContent
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Quick Switch settings", systemImage: "gearshape") {
                            showingSettings = true
                        }
                        .labelStyle(.iconOnly)
                        .disabled(guidingFirstApp)
                    }
                    if #available(iOS 26.0, *) {
                        ToolbarSpacer(.fixed, placement: .topBarTrailing)
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        addAppButton
                    }
                }
                .toolbarBackground(.hidden, for: .navigationBar)
                .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var launcherContent: some View {
        GeometryReader { geometry in
            let columns = resolvedGridColumns(for: geometry.size)
            ZStack {
                palette.background.ignoresSafeArea()
                VStack(spacing: 12) {
                    HStack {
                        QuickSwitchLogo(tile: tileRGB, accent: iconRGB)
                            .frame(width: 28, height: 28)
                        Text("Quick Switch")
                            .font(.title2.weight(.semibold))
                        Spacer()
                    }
                    .opacity(guidingFirstApp ? 0.3 : 1)
                    .disabled(guidingFirstApp)
                    .foregroundStyle(palette.headerInk)

                    if guidingFirstApp {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Add your first app").font(.headline)
                                Text("Tap + in the toolbar, then enter the app name and URL.")
                                    .font(.subheadline)
                            }
                            Spacer()
                            Button("Cancel") { guidingFirstApp = false }
                        }
                        .foregroundStyle(palette.headerInk)
                    }
                    GeometryReader { region in
                        let rows = LauncherGridLayout.rowCount(itemCount: launcherGridModel.occupied.count, columns: columns)
                        let cardHeight = launcherCardHeight(available: region.size.height, rows: rows, columns: columns)
                        let totalHeight = CGFloat(rows) * cardHeight + CGFloat(max(0, rows - 1)) * 12
                        if totalHeight <= region.size.height - 1 {
                            launcherGrid(columns: columns, cardHeight: cardHeight)
                                .frame(maxHeight: .infinity, alignment: .center)
                        } else {
                            ScrollView {
                                launcherGrid(columns: columns, cardHeight: cardHeight)
                                    .padding(.vertical, 2)
                            }
                            .defaultScrollAnchor(.top)
                        }
                    }
                    primaryButton
                        .frame(maxWidth: .infinity)
                        .accessibilityAction(named: Text("Edit primary button")) { editingPrimary = true }
                        .contextMenu {
                            Button("Edit primary button", systemImage: "pencil") { editingPrimary = true }
                        }
                        .opacity(guidingFirstApp ? 0.3 : 1)
                        .disabled(guidingFirstApp)

                }
                .padding(.horizontal, columns == 4 ? 20 : 14)
                .padding(.vertical, 10)
                .frame(maxWidth: launcherWidthLimit, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onCameraCaptureEvent(isEnabled: hardwareAvailable && hardware.selectedIndex != nil,
            primaryAction: { event in
                hardware.handle(event) { index in
                    if index == 0 { openPrimaryDestination() }
                    else if launcherGridModel.occupied.indices.contains(index - 1) {
                        open(launcherGridModel.occupied[index - 1])
                    }
                }
            }, secondaryAction: { _ in })
        .onChange(of: hardwareAvailable, initial: true) { _, available in
            if available { hardware.start(titles: hardwareTitles) }
            else { hardware.stop() }
        }
        .onChange(of: hardwareTitles) { _, titles in
            if hardwareAvailable { hardware.stop(); hardware.start(titles: titles) }
        }
        .onDisappear { hardware.stop() }
        .onChange(of: scenePhase) { old, new in
            if new == .active && old != .active { hardwareSuspended = false }
        }
        .onChange(of: hardwareEnabled) { _, enabled in
            if enabled { hardwareSuspended = false }
        }
        .sheet(isPresented: $showingSettings, onDismiss: {
            if pendingOnboardingAdd {
                pendingOnboardingAdd = false
                beginFirstAppGuide()
            }
        }) {
            SettingsView(
                openSystemSettings: {
                    PrivateCameraLaunch.open(bundleID: "com.apple.Preferences", log: probe.record)
                },
                addFirstApp: {
                    pendingOnboardingAdd = true
                    showingSettings = false
                }
            )
        }
        .sheet(item: $editingTile, onDismiss: {
            guard savedFirstAppDuringGuide else { return }
            savedFirstAppDuringGuide = false
            guidingFirstApp = false
            showingFirstAppCompletion = true
        }) { tile in
            TileEditor(tile: tile) { updated in
                guard let position = editingPosition else { return }
                var updatedGrid = launcherGridModel
                updatedGrid.set(updated, at: position)
                saveGrid(updatedGrid)
                if guidingFirstApp { savedFirstAppDuringGuide = true }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if guidingFirstApp {
                    Label("Give the app a name and URL, then tap Save to add it to your grid.", systemImage: "info.circle")
                        .font(.footnote)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(.bar)
                }
            }
            .presentationDetents(guidingFirstApp ? [.large] : [.medium, .large])
        }
        .sheet(isPresented: $showingReorder) {
            ReorderTiles(grid: launcherGridModel) { saveGrid($0) }
        }
        .sheet(isPresented: $editingPrimary) {
            PrimaryButtonEditor(title: primaryButtonTitle, method: cameraLaunchMethod, url: primaryButtonURL) {
                primaryButtonTitle = $0
                cameraLaunchMethod = $1
                primaryButtonURL = $2
            }
            .presentationDetents([.medium, .large])
        }
        .tint(palette.tint)
        .task {
            probe.markGridAppeared()
        }
        .onReceive(NotificationCenter.default.publisher(for: .quickSwitchOnboardingAddFirstApp)) { _ in
            if showingSettings { pendingOnboardingAdd = true }
            else { beginFirstAppGuide() }
        }
        .alert(Text(launcherAlertTitle), isPresented: Binding(
            get: { primaryError != nil || showingFirstAppCompletion },
            set: { if !$0 { clearLauncherAlert() } }
        )) {
            Button(showingFirstAppCompletion ? "Done" : "OK", role: .cancel) { clearLauncherAlert() }
        } message: {
            Text(primaryError ?? launcherAlertMessage)
        }
    }

    private func beginFirstAppGuide() {
        guidingFirstApp = true
    }

    private var launcherAlertTitle: String {
        if showingFirstAppCompletion { return String(localized: "Your first app is ready") }
        return String(localized: "Unable to open")
    }

    private var launcherAlertMessage: String {
        if showingFirstAppCompletion {
            return String(localized: "Tap it to open, or touch and hold to edit or move it.")
        }
        return ""
    }

    private func clearLauncherAlert() {
        // A failed destination handoff never backgrounds the launcher. Release
        // the launch guard here so a corrected tile or another app can open.
        if primaryError != nil { hardwareSuspended = false }
        primaryError = nil
        showingFirstAppCompletion = false
    }

    private func openPrimaryDestination() {
        withHardwareStopped { launchPrimaryDestination() }
    }

    private func launchPrimaryDestination() {
        if cameraLaunchMethod == "direct" {
            if let error = PrivateCameraLaunch.run(log: probe.record) {
                primaryError = String(localized: "\(error) Edit the large button and select Shortcut or URL.")
            }
            return
        }
        let configured = primaryButtonURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmed = configured.isEmpty ? "shortcuts://run-shortcut?name=Quick%20Switch%20Camera" : configured
        guard let url = URL(string: trimmed), url.scheme != nil else {
            primaryError = String(localized: "Edit the large button and enter a valid URL.")
            return
        }
        UIApplication.shared.open(url) { success in
            if !success { primaryError = String(localized: "No app could open this URL. Check the link in the button editor.") }
        }
    }

    private func open(_ destination: AppDestination) {
        withHardwareStopped { launch(destination) }
    }

    private func withHardwareStopped(_ action: @escaping () -> Void) {
        if hardwareEnabled {
            guard !hardwareSuspended else { return }
            hardwareSuspended = true
            hardware.stop(then: action)
        } else {
            action()
        }
    }

    private func launch(_ destination: AppDestination) {
        let address = destination.url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: address), url.scheme != nil else {
            probe.record("invalid URL for \(destination.name)")
            primaryError = String(localized: "Edit \(destination.name) and enter a valid URL.")
            return
        }
        UIApplication.shared.open(url) { success in
            probe.record("open \(destination.name): \(success)")
            if !success {
                primaryError = String(localized: "iOS couldn't open \(destination.name). Edit the tile to check its URL.")
            }
        }
    }

    private let launcherWidthLimit: CGFloat = 1100

    private func resolvedGridColumns(for size: CGSize) -> Int {
        LauncherGridLayout.columnCount(width: Double(size.width), height: Double(size.height),
                                        preference: launcherGridColumns)
    }

    private func launcherCardHeight(available: CGFloat, rows: Int, columns: Int) -> CGFloat {
        CGFloat(LauncherGridLayout.cardHeight(
            available: Double(available), rows: rows, spacing: 12,
            minimum: 72, maximum: columns == 2 ? 100 : 118))
    }

    private var primarySymbol: String {
        cameraLaunchMethod == "direct" || primaryButtonURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "camera.fill" : "arrow.up.right"
    }

    private var primaryButton: some View {
        Button(action: openPrimaryDestination) {
            Label(actionTitle, systemImage: primarySymbol)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .modifier(NativeProminentAction(tint: palette.accent))
        .overlay {
            if displayedHardwareSelection == 0 {
                Capsule().strokeBorder(palette.headerInk, lineWidth: 2)
                    .allowsHitTesting(false)
            }
        }
        .accessibilityAddTraits(displayedHardwareSelection == 0 ? .isSelected : [])
    }

    private var addAppButton: some View {
        Button {
            edit(position: launcherGridModel.occupied.count)
        } label: {
            Image(systemName: "plus")
                .font(.body.weight(.medium))
        }
        .labelStyle(.iconOnly)
        .symbolEffect(.bounce, value: guidingFirstApp)
        .accessibilityLabel(Text("Add app"))
        .accessibilityHint("Add an app to the launcher")
    }

    @ViewBuilder private func launcherGrid(columns: Int, cardHeight: CGFloat) -> some View {
        let layout = Array(repeating: GridItem(.flexible(), spacing: 12), count: columns)
        if #available(iOS 27.0, *) {
            LazyVGrid(columns: layout, spacing: 12) {
                ForEach(launcherGridModel.occupied) { destination in
                    launcherTile(destination, cardHeight: cardHeight)
                }
                .reorderable()
            }
            .reorderContainer(for: AppDestination.self, isEnabled: !guidingFirstApp) { difference in
                let anchor: UUID?
                switch difference.destination.position {
                case .before(let id): anchor = id
                case .end: anchor = nil
                }
                if let reordered = LauncherTileOrder.moving(difference.sources, before: anchor,
                                                            in: launcherGridModel.occupied) {
                    // The system already owns the lift/drop animation. Commit
                    // the new order without a second competing transition.
                    var transaction = Transaction(animation: nil)
                    transaction.disablesAnimations = true
                    withTransaction(transaction) {
                        saveGrid(LauncherGrid(slots: reordered.map(Optional.some)))
                    }
                }
            }
        } else {
            LazyVGrid(columns: layout, spacing: 12) {
                ForEach(launcherGridModel.occupied) { destination in
                    launcherTile(destination, cardHeight: cardHeight)
                }
            }
        }
    }

    private func launcherTile(_ destination: AppDestination, cardHeight: CGFloat) -> some View {
        let selected = isHardwareSelected(destination)
        return Button {
            probe.record("tile tapped: \(destination.name)")
            open(destination)
        } label: {
            ShortcutLauncherTile(title: destination.name, symbol: destination.displaySymbol,
                                 selected: selected, cardRGB: destination.effectiveCardRGB,
                                 palette: palette, height: cardHeight)
        }
        .buttonStyle(ShortcutPressStyle())
        .transition(.identity)
        .contentShape(.dragPreview, RoundedRectangle(cornerRadius: 23, style: .continuous))
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 23, style: .continuous))
        .accessibilityAction(named: Text("Edit app")) {
            if let position = position(of: destination) { edit(position: position) }
        }
        .accessibilityAction(named: Text("Move earlier")) {
            if let position = position(of: destination) { moveTile(from: position, by: -1) }
        }
        .accessibilityAction(named: Text("Move later")) {
            if let position = position(of: destination) { moveTile(from: position, by: 1) }
        }
        .accessibilityLabel(Text(destination.name))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityHint("Position \((position(of: destination) ?? 0) + 1) of \(launcherGridModel.occupied.count)")
        .contextMenu {
            Button("Edit app", systemImage: "pencil") {
                if let position = position(of: destination) { edit(position: position) }
            }
            if #unavailable(iOS 27.0) {
                Button("Rearrange apps", systemImage: "line.3.horizontal") { showingReorder = true }
            }
            Divider()
            Button("Remove from Quick Switch", systemImage: "trash", role: .destructive) {
                guard let position = position(of: destination) else { return }
                var updatedGrid = launcherGridModel
                updatedGrid.remove(at: position)
                saveGrid(updatedGrid)
            }
        }
        .opacity(guidingFirstApp ? 0.3 : 1)
        .disabled(guidingFirstApp)
    }

    private func position(of destination: AppDestination) -> Int? {
        launcherGridModel.occupied.firstIndex { $0.id == destination.id }
    }
}
