import SwiftUI
import UIKit

/// Presentation only. The design experiment never changes stored destinations.
struct LauncherPalette {
    let system: Bool
    let backgroundRGB: Int
    let tileRGB: Int
    let accentRGB: Int
    let dark: Bool

    var background: Color {
        system ? Color(uiColor: .systemGroupedBackground) : Color(hex: UInt(backgroundRGB))
    }
    var accent: Color { Color(hex: UInt(accentRGB)) }
    var tint: Color {
        guard system else { return Color(hex: 0xCAB2FC) }
        let surface = dark ? 0x000000 : 0xF2F2F7
        if contrastRatio(accentRGB, surface) >= 4.5 { return accent }
        return .primary
    }
    var tileInk: Color { system ? .primary : readableColor(accentRGB, on: tileRGB) }
    var selectedInk: Color { readableColor(0xFFFFFF, on: accentRGB) }
    var headerInk: Color { system ? .primary : readableColor(0xFFFFFF, on: backgroundRGB) }
    var tileSurface: Color {
        system ? Color(uiColor: .secondarySystemGroupedBackground) : Color(hex: UInt(tileRGB))
    }
}

/// A shallow tonal gradient. Pick one ink colour that remains readable at
/// both ends, rather than assuming a user-selected accent can be used as text.
struct ShortcutCardColors {
    let base: Int
    private let resolution: (base: Int, foreground: Int)

    init(base: Int) {
        self.base = base
        self.resolution = Self.resolve(base: base)
    }

    private static func mix(_ start: Int, _ target: Int, amount: Double) -> Int {
        func channel(_ shift: Int) -> Int {
            let startChannel = Double((start >> shift) & 255)
            let end = Double((target >> shift) & 255)
            return Int((startChannel + (end - startChannel) * amount).rounded())
        }
        return (channel(16) << 16) | (channel(8) << 8) | channel(0)
    }

    private static func candidate(base: Int, foreground: Int, toward target: Int) -> (base: Int, amount: Double)? {
        for step in 0...100 {
            let amount = Double(step) / 100
            let candidate = mix(base, target, amount: amount)
            let top = mix(candidate, 0xFFFFFF, amount: 0.10)
            let bottom = mix(candidate, 0x000000, amount: 0.16)
            if min(contrastRatio(foreground, top), contrastRatio(foreground, bottom)) >= 4.5 {
                return (candidate, amount)
            }
        }
        return nil
    }

    private static func resolve(base: Int) -> (base: Int, foreground: Int) {
        let white = candidate(base: base, foreground: 0xFFFFFF, toward: 0x000000)
        let black = candidate(base: base, foreground: 0x000000, toward: 0xFFFFFF)
        switch (white, black) {
        case let (.some(light), .some(dark)):
            return light.amount <= dark.amount
                ? (light.base, 0xFFFFFF) : (dark.base, 0x000000)
        case let (.some(light), .none): return (light.base, 0xFFFFFF)
        case let (.none, .some(dark)): return (dark.base, 0x000000)
        case (.none, .none):
            let whiteContrast = contrastRatio(0xFFFFFF, base)
            let blackContrast = contrastRatio(0x000000, base)
            return (base, whiteContrast >= blackContrast ? 0xFFFFFF : 0x000000)
        }
    }

    var top: Int { Self.mix(resolution.base, 0xFFFFFF, amount: 0.10) }
    var bottom: Int { Self.mix(resolution.base, 0x000000, amount: 0.16) }
    var ink: Color { Color(hex: UInt(resolution.foreground)) }
    var gradient: LinearGradient {
        LinearGradient(colors: [top, bottom].map { Color(hex: UInt($0)) },
                              startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// Use a real system button style, not a painted imitation of Liquid Glass.
struct NativeProminentAction: ViewModifier {
    let tint: Color

    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .tint(tint)
        } else {
            content.buttonStyle(.borderedProminent).controlSize(.large).tint(tint)
        }
    }
}

/// A shared destination tile face. Native Button and context-menu behavior are
/// owned by ContentView, not this decorative view.
struct ShortcutLauncherTile: View {
    let title: String?
    let symbol: String
    let selected: Bool
    let cardRGB: Int
    let palette: LauncherPalette
    let height: CGFloat
    @ScaledMetric(relativeTo: .title2) private var iconSize: CGFloat = 25

    private var fittedIconSize: CGFloat { min(iconSize, max(18, height * 0.28)) }
    private var verticalPadding: CGFloat { min(13, max(8, height * 0.12)) }
    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 23, style: .continuous) }

    var body: some View {
        let colors = ShortcutCardColors(base: cardRGB)
        ZStack(alignment: .topLeading) {
            if let title {
                VStack(alignment: .leading, spacing: 7) {
                    Image(systemName: symbol)
                        .font(.system(size: fittedIconSize, weight: .semibold))
                        .frame(height: fittedIconSize + 3, alignment: .leading)
                    Spacer(minLength: 3)
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .foregroundStyle(colors.ink)
            } else {
                Image(systemName: "plus")
                    .font(.system(size: fittedIconSize, weight: .medium))
                    .foregroundStyle(selected ? colors.ink : Color.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, verticalPadding)
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background {
            if title != nil || selected {
                shape.fill(colors.gradient)
            } else {
                shape.fill(palette.tileSurface)
            }
        }
        .overlay {
            if selected {
                ZStack {
                    shape.strokeBorder(.black.opacity(0.75), lineWidth: 5)
                    shape.strokeBorder(.white, lineWidth: 2.5)
                        .padding(1.25)
                }
                .allowsHitTesting(false)
            }
        }
        .shadow(color: selected ? Color.white.opacity(0.22) : .clear,
                radius: selected ? 6 : 0)
        .contentShape(shape)
    }
}

/// Press feedback without the automatic button opacity fade, which also
/// affects the snapshot SwiftUI takes when a card is lifted.
struct ShortcutPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.975 : 1)
            .brightness(configuration.isPressed ? 0.055 : 0)
            .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: configuration.isPressed)
    }
}
