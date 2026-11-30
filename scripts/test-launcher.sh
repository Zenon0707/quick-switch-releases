#!/bin/sh
set -eu

repo_root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -r "$test_dir"' EXIT

cat "$repo_root/CameraControlRouter/AppDestination.swift" \
    "$repo_root/CameraControlRouter/LauncherTileOrder.swift" \
    "$repo_root/CameraControlRouter/OnboardingEligibility.swift" > "$test_dir/LauncherTests.swift"
cat >> "$test_dir/LauncherTests.swift" <<'SWIFT'

let legacy = """
[{"id":"337ACA54-ED18-4A42-B165-F2617025D76E","name":"X","symbol":"app.fill","url":"https://x.com"}]
"""
var tiles = AppDestination.decode(legacy)
precondition(tiles[0].displaySymbol == "xmark")
precondition(!tiles[0].usesSuggestedURL && !tiles[0].usesSuggestedAppIcon)
tiles[0].usesExplicitAppIcon = true
let decoded = AppDestination.decode(AppDestination.encode(tiles))
precondition(decoded[0].id == tiles[0].id && decoded[0].displaySymbol == "app.fill")
tiles[0].symbol = "star.fill"
precondition(AppDestination.decode(AppDestination.encode(tiles))[0].displaySymbol == "star.fill")

let roster = AppDestination.defaults
let firstID = roster[0].id
let moved = LauncherTileOrder.moving(firstID, to: 2, in: roster)!
precondition(moved.map(\.id) == [roster[1].id, roster[2].id, firstID, roster[3].id])
precondition(AppDestination.decode(AppDestination.encode(moved)).map(\.id) == moved.map(\.id))
precondition(LauncherTileOrder.moving(firstID, to: 8, in: roster) == nil)
precondition(LauncherTileOrder.moving(firstID, to: -1, in: roster) == nil)
precondition(LauncherTileOrder.moving(firstID, to: 0, in: roster) == nil)
precondition(LauncherTileOrder.moving(UUID(), to: 1, in: roster) == nil)
precondition(LauncherTileOrder.moving([firstID], before: nil, in: roster)?.map(\.id) == [roster[1].id, roster[2].id, roster[3].id, firstID])
precondition(LauncherTileOrder.moving([roster[2].id], before: firstID, in: roster)?.map(\.id) == [roster[2].id, firstID, roster[1].id, roster[3].id])
precondition(LauncherTileOrder.moving([roster[1].id, roster[2].id], before: nil, in: roster)?.map(\.id) == [firstID, roster[3].id, roster[1].id, roster[2].id])
precondition(LauncherTileOrder.moving([firstID], before: firstID, in: roster) == nil)
precondition(LauncherTileOrder.moving([UUID()], before: nil, in: roster) == nil)
let fitHeight = LauncherGridLayout.cardHeight(available: 392, rows: 4, spacing: 12, minimum: 72, maximum: 100)
precondition(4 * fitHeight + 36 <= 390)
precondition(LauncherGridLayout.cardHeight(available: 180, rows: 4, spacing: 12, minimum: 72, maximum: 100) == 72)
let overflow = roster + (0..<6).map { AppDestination(name: "Test \($0)", symbol: "app.fill", url: "https://example.com") }
precondition(LauncherTileOrder.moving(firstID, to: 8, in: overflow)?[8].id == firstID)
let overflowGrid = LauncherGrid(slots: overflow.map(Optional.some))
precondition(overflowGrid.occupied.count == 10)
precondition(AppDestination.decodeGrid(AppDestination.encodeGrid(overflowGrid)).occupied.count == 10)
precondition(LauncherGridLayout.columnCount(width: 466, height: 678, preference: 0) == 2)
precondition(LauncherGridLayout.columnCount(width: 951, height: 669, preference: 0) == 4)
precondition(LauncherGridLayout.columnCount(width: 951, height: 669, preference: 3) == 3)
precondition(LauncherGridLayout.rowCount(itemCount: 8, columns: 2) == 4)
precondition(LauncherGridLayout.rowCount(itemCount: 8, columns: 4) == 2)
precondition(LauncherGridLayout.rowCount(itemCount: 10, columns: 4) == 3)

let five = roster + [AppDestination(name: "X", symbol: "app.fill", url: "twitter://")]
let legacyGrid = AppDestination.decodeGrid(AppDestination.encode(five))
precondition(legacyGrid.slots.count == 5)
precondition(legacyGrid.slots.prefix(5).compactMap { $0 }.map(\.id) == five.map(\.id))
precondition(legacyGrid.slots.dropFirst(5).allSatisfy { $0 == nil })
var fixedGrid = legacyGrid
fixedGrid.remove(at: 1)
precondition(fixedGrid.slots.count == 4 && fixedGrid[1]?.id == five[2].id)
fixedGrid.swap(1, 3)
precondition(fixedGrid[1]?.id == five[4].id && fixedGrid[3]?.id == five[2].id)
let roundTrippedGrid = AppDestination.decodeGrid(AppDestination.encodeGrid(fixedGrid))
precondition(roundTrippedGrid.slots.count == 4 && roundTrippedGrid[3]?.id == five[2].id)
precondition(AppDestination.decodeGrid("[]").occupied.isEmpty)

let oldFixedJSON = String(data: try! JSONEncoder().encode([Optional(five[0]), nil, Optional(five[1]), nil]), encoding: .utf8)!
let migratedFixedGrid = AppDestination.decodeGrid(oldFixedJSON)
precondition(migratedFixedGrid.occupied.map(\.id) == [five[0].id, five[1].id])
var appendedGrid = migratedFixedGrid
appendedGrid.set(five[2], at: appendedGrid.occupied.count)
precondition(appendedGrid.occupied.map(\.id) == [five[0].id, five[1].id, five[2].id])
appendedGrid.remove(at: 1)
precondition(appendedGrid.occupied.map(\.id) == [five[0].id, five[2].id])

let instagram = AppDestination(name: "Instagram", symbol: "camera.aperture", url: "instagram://")
let snapchat = AppDestination(name: "Snapchat", symbol: "camera", url: "snapchat://")
precondition(instagram.effectiveCardRGB == 0xD84262)
precondition(snapchat.effectiveCardRGB == 0xFFEC00)
precondition(AppDestination.decode(legacy)[0].effectiveCardRGB == AppDestination.decode(legacy)[0].effectiveCardRGB)
var renamed = instagram
renamed.name = "Not Instagram"
precondition(renamed.effectiveCardRGB == instagram.effectiveCardRGB)
precondition(Set((0..<100).map { _ in AppDestination(name: "Same name", symbol: "app.fill", url: "test://").effectiveCardRGB }).count > 1)
var customColour = instagram
customColour.cardRGB = 0x22AA88
let restoredColour = AppDestination.decode(AppDestination.encode([customColour]))[0]
precondition(restoredColour.cardRGB == 0x22AA88 && restoredColour.effectiveCardRGB == 0x22AA88)
precondition(AppDestination.decode(AppDestination.encode([instagram]))[0].cardRGB == nil)
precondition(AppDestination.brandCardRGB(for: "sms:") == 0x007AFF)
precondition(AppDestination.brandCardRGB(for: "spotify://") == 0x1DB954)
precondition(AppDestination.brandCardRGB(for: "discord://") == 0x5865F2)
precondition(AppDestination.brandCardRGB(for: "twitter://") == 0x48484A)
let legacyAuto = """
[{"id":"337ACA54-ED18-4A42-B165-F2617025D76E","name":"Instagram","symbol":"app.fill","url":"instagram://","cardRGB":\(AppDestination.randomCardRGB(for: UUID(uuidString: "337ACA54-ED18-4A42-B165-F2617025D76E")!))}]
"""
precondition(AppDestination.decode(legacyAuto)[0].cardRGB == nil)
precondition(AppDestination.decode(legacyAuto)[0].effectiveCardRGB == 0xD84262)
var explicitRandom = instagram
explicitRandom.cardRGB = AppDestination.randomCardRGB(for: instagram.id)
precondition(AppDestination.decode(AppDestination.encode([explicitRandom]))[0].cardRGB == explicitRandom.cardRGB)
precondition(AppURLSuggestion.recognizes(url: "spotify://"))
precondition(AppURLSuggestion.recognizes(url: "shortcuts://run-shortcut?name=Torch"))
precondition(AppURLSuggestion.recognizes(url: "https://example.com"))
precondition(!AppURLSuggestion.recognizes(url: "https://"))
precondition(!AppURLSuggestion.recognizes(url: "unknown-custom://"))
precondition(AppURLSuggestion.recognizes(url: "unknown-custom://", directory: ["test": "unknown-custom://"]))
let directoryFixture = """
== Apple Services
|===
|Application/Service |AppURL | Notes

|Example One
|`example-one://`
|

|Bad URL
|`https://`
|

|Deep link
|`example://run?input=foo`
|

|Duplicate
|`one://`
|

|Duplicate
|`two://`
|

|===
== Settings.app (Preferences)
|===
|Ignore Me
|`prefs://`
|
|===
"""
let directory = CommunityURLDirectory.parse(directoryFixture)
precondition(directory == ["exampleone": "example-one://"])
var directoryTile = AppDestination(name: "Example One", symbol: "app.fill", url: "")
directoryTile.applyNameSuggestion(directory: directory)
precondition(directoryTile.url == "example-one://" && directoryTile.usesSuggestedURL && directoryTile.isUnverifiedURLCandidate)
directoryTile.url = "manual://"
directoryTile.usesSuggestedURL = false
directoryTile.applyNameSuggestion(directory: directory)
precondition(directoryTile.url == "manual://")
if let file = ProcessInfo.processInfo.environment["QUICK_SWITCH_DIRECTORY_FIXTURE"] {
    let live = CommunityURLDirectory.parse(try! String(contentsOfFile: file, encoding: .utf8))
    precondition(live.count >= 30 && live["bambuhandy"] == "bambulab://" && live["duolingo"] == "duolingo://")
    print("Community directory: \(live.count) distinct bare launch schemes")
}

for (name, url, symbol) in [
    ("Instagram", "instagram://", "camera.aperture"),
    (" SNAPCHAT ", "snapchat://", "camera"),
    ("Spotify", "spotify://", "waveform"),
    ("Discord", "discord://", "bubble.left.and.bubble.right.fill"),
    ("Twitter", "twitter://", "xmark"),
    ("X", "twitter://", "xmark")
] {
    let suggested = AppURLSuggestion.applying(to: AppDestination(name: name, symbol: "app.fill", url: ""))
    precondition(suggested.url == url && suggested.symbol == symbol)
    precondition(LauncherIcon(rawValue: suggested.symbol) != nil)
}
precondition(Set(LauncherIcon.allCases.map(\.rawValue)).count == LauncherIcon.allCases.count)
precondition(AppDestination.defaults.allSatisfy { LauncherIcon(rawValue: $0.symbol) != nil })
precondition(AppURLSuggestion.matching(name: "X (formerly Twitter)")?.url == "twitter://")
precondition(AppURLSuggestion.matching(name: " IÑSTAGRAM! ")?.symbol == "camera.aperture")
let manualURL = AppDestination(name: "Instagram", symbol: "star.fill", url: "https://example.com", usesExplicitAppIcon: true)
let preservedManual = AppURLSuggestion.applying(to: manualURL)
precondition(preservedManual.url == manualURL.url && preservedManual.symbol == manualURL.symbol)

var auto = AppDestination(name: "Instagram", symbol: "app.fill", url: "")
auto.applyNameSuggestion()
precondition(auto.url == "instagram://" && auto.symbol == "camera.aperture")
precondition(auto.usesSuggestedURL && auto.usesSuggestedAppIcon)
auto.name = "Spotify"
auto.applyNameSuggestion()
precondition(auto.url == "spotify://" && auto.symbol == "waveform")
let autoRoundTrip = AppDestination.decode(AppDestination.encode([auto]))[0]
precondition(autoRoundTrip.usesSuggestedURL && autoRoundTrip.usesSuggestedAppIcon)

var manualOverride = autoRoundTrip
manualOverride.url = "https://open.spotify.com/"
manualOverride.usesSuggestedURL = false
manualOverride.symbol = "star.fill"
manualOverride.usesSuggestedAppIcon = false
manualOverride.usesExplicitAppIcon = true
manualOverride.name = "X"
manualOverride.applyNameSuggestion()
precondition(manualOverride.url == "https://open.spotify.com/" && manualOverride.symbol == "star.fill")
let manualOverrideAgain = AppDestination.decode(AppDestination.encode([manualOverride]))[0]
precondition(manualOverrideAgain.url == manualOverride.url && manualOverrideAgain.symbol == "star.fill")

var resetUnknown = auto
resetUnknown.name = "Unknown App"
resetUnknown.applyNameSuggestion()
precondition(resetUnknown.url == "unknownapp://" && resetUnknown.isUnverifiedURLCandidate && resetUnknown.symbol == "app.fill")

let schemeOnly = AppDestination(name: "My music", symbol: "app.fill", url: "spotify:track:123")
precondition(schemeOnly.displaySymbol == "waveform")
let schemeOnlySuggestion = AppURLSuggestion.applying(to: schemeOnly)
precondition(schemeOnlySuggestion.url == schemeOnly.url && schemeOnlySuggestion.symbol == "waveform")
let unknownScheme = AppDestination(name: "Mystery", symbol: "app.fill", url: "mysteryapp://open")
precondition(unknownScheme.displaySymbol == "app.fill")
var unknownCandidate = AppDestination(name: "Café Social 2.0", symbol: "app.fill", url: "")
unknownCandidate.applyNameSuggestion()
precondition(unknownCandidate.url == "cafesocial20://")
precondition(unknownCandidate.usesSuggestedURL && unknownCandidate.isUnverifiedURLCandidate)
let candidateRoundTrip = AppDestination.decode(AppDestination.encode([unknownCandidate]))[0]
precondition(candidateRoundTrip.url == "cafesocial20://" && candidateRoundTrip.isUnverifiedURLCandidate)
unknownCandidate.name = "New App"
unknownCandidate.applyNameSuggestion()
precondition(unknownCandidate.url == "newapp://" && unknownCandidate.isUnverifiedURLCandidate)
unknownCandidate.url = "https://apps.example/"
unknownCandidate.usesSuggestedURL = false
unknownCandidate.isUnverifiedURLCandidate = false
unknownCandidate.name = "Another App"
unknownCandidate.applyNameSuggestion()
precondition(unknownCandidate.url == "https://apps.example/" && !unknownCandidate.isUnverifiedURLCandidate)
var noCandidate = AppDestination(name: "!!!", symbol: "app.fill", url: "")
noCandidate.applyNameSuggestion()
precondition(noCandidate.url.isEmpty && !noCandidate.isUnverifiedURLCandidate)

precondition(OnboardingEligibility.shouldShow(completed: false, hadCameraAuthorization: false, savedValues: [:]))
precondition(!OnboardingEligibility.shouldShow(completed: true, hadCameraAuthorization: false, savedValues: [:]))
precondition(!OnboardingEligibility.shouldShow(completed: false, hadCameraAuthorization: true, savedValues: [:]))
for preferences in [["configuredApps": "[]"], ["tileRGB": 0xCAB2FC], ["wallpaper": Data()]] as [[String: Any]] {
    precondition(!OnboardingEligibility.shouldShow(completed: false, hadCameraAuthorization: false, savedValues: preferences))
}

print("Launcher ordering, dynamic grid migration, per-app colours, URL suggestions, icon persistence, and onboarding checks passed.")
SWIFT
swift -module-cache-path "$test_dir/module-cache" "$test_dir/LauncherTests.swift"
