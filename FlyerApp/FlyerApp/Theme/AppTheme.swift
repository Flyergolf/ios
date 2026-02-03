import SwiftUI

struct AppTheme {
    var colors: ThemeColors
    var spacing: ThemeSpacing
    var borderRadius: ThemeBorderRadius
    var typography: ThemeTypography

    static let defaultLight = AppTheme(
        colors: ThemeColors(
            primary: Color(hex: "#FF6B35"),
            secondary: Color(hex: "#5856D6"),
            accent: Color(hex: "#FF9500"),
            background: Color(hex: "#F5F5F5"),
            surface: .white,
            text: Color(hex: "#1A1A1A"),
            textSecondary: Color(hex: "#666666"),
            border: Color(hex: "#E0E0E0"),
            error: Color(hex: "#FF3B30"),
            success: Color(hex: "#34C759"),
            warning: Color(hex: "#FF9500"),
            info: Color(hex: "#007AFF")
        ),
        spacing: .default,
        borderRadius: .default,
        typography: .default
    )

    static let defaultDark = AppTheme(
        colors: ThemeColors(
            primary: Color(hex: "#FF6B35"),
            secondary: Color(hex: "#7B79E8"),
            accent: Color(hex: "#FFB340"),
            background: Color(hex: "#1A1A1A"),
            surface: Color(hex: "#2C2C2E"),
            text: Color(hex: "#F5F5F5"),
            textSecondary: Color(hex: "#999999"),
            border: Color(hex: "#3A3A3C"),
            error: Color(hex: "#FF453A"),
            success: Color(hex: "#30D158"),
            warning: Color(hex: "#FFD60A"),
            info: Color(hex: "#0A84FF")
        ),
        spacing: .default,
        borderRadius: .default,
        typography: .default
    )
}

struct ThemeColors {
    var primary: Color
    var secondary: Color
    var accent: Color
    var background: Color
    var surface: Color
    var text: Color
    var textSecondary: Color
    var border: Color
    var error: Color
    var success: Color
    var warning: Color
    var info: Color
}

struct ThemeSpacing {
    var xs: CGFloat = 4
    var sm: CGFloat = 8
    var md: CGFloat = 16
    var lg: CGFloat = 24
    var xl: CGFloat = 32

    static let `default` = ThemeSpacing()
}

struct ThemeBorderRadius {
    var sm: CGFloat = 4
    var md: CGFloat = 8
    var lg: CGFloat = 12
    var xl: CGFloat = 16
    var full: CGFloat = 9999

    static let `default` = ThemeBorderRadius()
}

struct ThemeTypography {
    var fontFamily: String = "System"
    var xs: CGFloat = 12
    var sm: CGFloat = 14
    var md: CGFloat = 16
    var lg: CGFloat = 18
    var xl: CGFloat = 24
    var xxl: CGFloat = 32

    static let `default` = ThemeTypography()
}

// MARK: - Color Hex Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
