import SwiftUI

private func luminance(_ rgb: Int) -> Double {
    func channel(_ shift: Int) -> Double {
        let value = Double((rgb >> shift) & 255) / 255
        return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
}

func contrastRatio(_ first: Int, _ second: Int) -> Double {
    let a = luminance(first)
    let b = luminance(second)
    return (max(a, b) + 0.05) / (min(a, b) + 0.05)
}

func readableColor(_ preferred: Int, on background: Int) -> Color {
    let foreground = luminance(preferred)
    let base = luminance(background)
    let contrast = (max(foreground, base) + 0.05) / (min(foreground, base) + 0.05)
    if contrast >= 4.5 { return Color(hex: UInt(preferred)) }
    return (base + 0.05) / 0.05 >= 1.05 / (base + 0.05) ? .black : .white
}

extension Color {
    init(hex: UInt) {
        self.init(red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }
}
