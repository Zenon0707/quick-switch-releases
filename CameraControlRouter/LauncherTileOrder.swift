import Foundation

enum LauncherTileOrder {
    /// Apply a native reorder difference using stable IDs, not stale indexes.
    /// Nil destination means append. Preserve the order of multiple dragged items.
    static func moving(_ ids: [UUID], before anchor: UUID?, in items: [AppDestination]) -> [AppDestination]? {
        let sources = Set(ids)
        guard !sources.isEmpty, sources.isSubset(of: Set(items.map(\.id))) else { return nil }
        if let anchor, sources.contains(anchor) { return nil }
        let dragged = items.filter { sources.contains($0.id) }
        var remaining = items.filter { !sources.contains($0.id) }
        let index: Int
        if let anchor {
            guard let found = remaining.firstIndex(where: { $0.id == anchor }) else { return nil }
            index = found
        } else {
            index = remaining.count
        }
        remaining.insert(contentsOf: dragged, at: index)
        return remaining.map(\.id) == items.map(\.id) ? nil : remaining
    }

    /// Reorder the compact destination list. The grid creates rows as needed.
    static func moving(_ id: UUID, to slot: Int, in items: [AppDestination]) -> [AppDestination]? {
        guard items.indices.contains(slot),
              let source = items.firstIndex(where: { $0.id == id }),
              source != slot else { return nil }

        var updated = items
        let tile = updated.remove(at: source)
        updated.insert(tile, at: slot)
        return updated
    }
}

enum LauncherGridLayout {
    /// Automatic mode is 2 columns on the folded portrait display and 4 on
    /// the wider unfolded display. A manual 2/3/4-column preference wins.
    static func columnCount(width: Double, height: Double, preference: Int) -> Int {
        if [2, 3, 4].contains(preference) { return preference }
        return width > height * 1.08 ? 4 : 2
    }

    // The caller supplies the *actual* middle region after header and Camera
    // have been laid out. Reserve a point for rounding and never silently clip.
    static func cardHeight(available: Double, rows: Int, spacing: Double,
                           minimum: Double, maximum: Double) -> Double {
        guard rows > 0 else { return minimum }
        let fitted = floor((available - 2 - Double(rows - 1) * spacing) / Double(rows))
        return min(maximum, max(minimum, fitted))
    }

    static func rowCount(itemCount: Int, columns: Int) -> Int {
        guard itemCount > 0, columns > 0 else { return 0 }
        return Int(ceil(Double(itemCount) / Double(columns)))
    }
}
