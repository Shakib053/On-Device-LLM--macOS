import SwiftUI

/// Design tokens shared across the app, mirroring the amber/graphite
/// "silicon glow" theme from the original interactive prototype.
enum Theme {
    static let bgWindow = Color(hex: 0x131315)
    static let bgSidebar = Color(hex: 0x19191c)
    static let bgPanel = Color(hex: 0x1e1e21)
    static let bgElevated = Color(hex: 0x27272b)
    static let bgElevatedHover = Color(hex: 0x2e2e33)

    static let border = Color.white.opacity(0.07)
    static let borderStrong = Color.white.opacity(0.13)

    static let textPrimary = Color(hex: 0xf1f1ef)
    static let textSecondary = Color(hex: 0x9c9ca3)
    static let textTertiary = Color(hex: 0x65656b)

    static let accent = Color(hex: 0xffb454)
    static let accentStrong = Color(hex: 0xffc97a)
    static let accentDim = Color(hex: 0xffb454, opacity: 0.14)
    static let accentDim2 = Color(hex: 0xffb454, opacity: 0.28)

    static let success = Color(hex: 0x6fcf97)
    static let danger = Color(hex: 0xe77272)
    static let userBubble = Color(hex: 0x2c2620)
    static let onAccent = Color(hex: 0x241a0a)

    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xff) / 255
        let g = Double((hex >> 8) & 0xff) / 255
        let b = Double(hex & 0xff) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}
