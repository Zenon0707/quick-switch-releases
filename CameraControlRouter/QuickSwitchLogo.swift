import SwiftUI

struct QuickSwitchLogo: View {
    let background: Int
    let tile: Int
    let accent: Int

    init(background: Int = 0x0F0D1F, tile: Int = 0xCAB2FC, accent: Int = 0x4E3CE6) {
        self.background = background
        self.tile = tile
        self.accent = accent
    }

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let unit = side / 15
            VStack(spacing: unit) {
                ForEach(0..<3) { row in
                    HStack(spacing: unit) {
                        ForEach(0..<3) { column in
                            let isAccent = row == 2 && column == 2
                            let fill = isAccent ? accent : tile
                            let shape = RoundedRectangle(cornerRadius: unit * 0.8)
                            shape.fill(Color(hex: UInt(fill)))
                                .overlay {
                                    if contrastRatio(fill, background) < 3 {
                                        shape.strokeBorder(readableColor(fill, on: background), lineWidth: unit * 0.45)
                                    }
                                    if isAccent && contrastRatio(accent, tile) < 3 {
                                        Circle().fill(readableColor(tile, on: accent))
                                            .frame(width: unit, height: unit)
                                    }
                                }
                                .frame(width: unit * 3, height: unit * 3)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .background(Color(hex: UInt(background)), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityHidden(true)
    }
}
