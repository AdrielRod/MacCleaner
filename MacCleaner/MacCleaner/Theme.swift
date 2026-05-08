import SwiftUI
import AppKit

enum Theme {
    enum Color {
        static let bgPrimary    = adaptive(light: hex(0xFCFCFC), dark: hex(0x1C1C1C))
        static let bgSidebar    = adaptive(light: hex(0xF4F4F4), dark: hex(0x161616))
        static let textPrimary  = adaptive(light: hex(0x1C1C1C), dark: hex(0xFCFCFC))
        static let textSecondary = adaptive(light: hex(0x1C1C1C, alpha: 0.60), dark: hex(0xFCFCFC, alpha: 0.55))
        static let textTertiary = adaptive(light: hex(0x1C1C1C, alpha: 0.40), dark: hex(0xFCFCFC, alpha: 0.40))
        static let border       = adaptive(light: hex(0x1C1C1C, alpha: 0.06), dark: hex(0xFCFCFC, alpha: 0.06))
        static let track        = adaptive(light: hex(0x1C1C1C, alpha: 0.08), dark: hex(0xFCFCFC, alpha: 0.08))
        static let accent       = SwiftUI.Color(red: 0x24/255, green: 0x81/255, blue: 0xFF/255)
        static let accentForeground = SwiftUI.Color(red: 0xFC/255, green: 0xFC/255, blue: 0xFC/255)
        static let warning      = SwiftUI.Color.orange
    }

    struct FontStyle {
        let font: Font
        let tracking: CGFloat
        let uppercase: Bool

        init(font: Font, tracking: CGFloat = 0, uppercase: Bool = false) {
            self.font = font
            self.tracking = tracking
            self.uppercase = uppercase
        }
    }

    enum Typography {
        static let display     = FontStyle(font: .system(size: 64, weight: .bold), tracking: -1.5)
        static let displayUnit = FontStyle(font: .system(size: 22, weight: .medium))
        static let title       = FontStyle(font: .system(size: 18, weight: .semibold))
        static let body        = FontStyle(font: .system(size: 13, weight: .regular))
        static let bodyMedium  = FontStyle(font: .system(size: 13, weight: .medium))
        static let caption     = FontStyle(font: .system(size: 11, weight: .semibold), tracking: 1.5, uppercase: true)
        static let mono        = FontStyle(font: .system(size: 12, weight: .regular, design: .monospaced))
    }

    enum Spacing {
        static let xs:   CGFloat = 4
        static let sm:   CGFloat = 8
        static let md:   CGFloat = 12
        static let lg:   CGFloat = 16
        static let xl:   CGFloat = 24
        static let xxl:  CGFloat = 32
        static let xxxl: CGFloat = 40
    }

    enum Radius {
        static let item:   CGFloat = 6
        static let button: CGFloat = 8
        static let panel:  CGFloat = 12
    }
}

extension View {
    func fontStyle(_ style: Theme.FontStyle) -> some View {
        modifier(FontStyleModifier(style: style))
    }
}

private struct FontStyleModifier: ViewModifier {
    let style: Theme.FontStyle

    func body(content: Content) -> some View {
        let base = content.font(style.font).tracking(style.tracking)
        if style.uppercase {
            return AnyView(base.textCase(.uppercase))
        }
        return AnyView(base)
    }
}

private func hex(_ value: UInt32, alpha: Double = 1) -> NSColor {
    NSColor(
        red:   Double((value >> 16) & 0xFF) / 255,
        green: Double((value >> 8) & 0xFF) / 255,
        blue:  Double(value & 0xFF) / 255,
        alpha: alpha
    )
}

private func adaptive(light: NSColor, dark: NSColor) -> SwiftUI.Color {
    SwiftUI.Color(NSColor(name: nil, dynamicProvider: { appearance in
        let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return isDark ? dark : light
    }))
}

func formatBytesParts(_ bytes: Int64) -> (number: String, unit: String) {
    if bytes == 0 { return ("0", "B") }
    let s = ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    let parts = s.split(separator: " ", maxSplits: 1).map(String.init)
    if parts.count == 2 { return (parts[0], parts[1]) }
    return (s, "")
}
