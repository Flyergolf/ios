import SwiftUI
import CoreText

struct AppTheme {
    var colors: ThemeColors
    var spacing: ThemeSpacing
    var borderRadius: ThemeBorderRadius
    var typography: ThemeTypography

    static let defaultLight = AppTheme(
        colors: ThemeColors(
            primary: Color(hex: "#F7357B"),
            secondary: Color(hex: "#F9679E"),
            accent: Color(hex: "#D42265"),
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
            primary: Color(hex: "#F7357B"),
            secondary: Color(hex: "#F9679E"),
            accent: Color(hex: "#D42265"),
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
    var fontFamily: String = "Outfit"
    var xs: CGFloat = 12
    var sm: CGFloat = 14
    var md: CGFloat = 16
    var lg: CGFloat = 18
    var xl: CGFloat = 24
    var xxl: CGFloat = 32

    static let `default` = ThemeTypography()
}

// MARK: - Outfit Font Helper

extension Font {
    /// Returns the Outfit typeface at the requested size and weight.
    ///
    /// Uses UIFont with an explicit `wght` variation axis value so that the full
    /// weight range of the variable font (100–900) is reachable. SwiftUI's
    /// `.weight()` modifier does not drive variable font axes reliably.
    static func outfit(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        // Use the UIFont variation axis only for heavy weights where SwiftUI's
        // .weight() modifier can't reliably drive the wght axis. For lighter
        // weights use .custom() directly to preserve correct glyph metrics
        // (the UIFont path subtly widens the space advance at lower weights).
        switch weight {
        case .bold, .heavy, .black:
            return Font(UIFont.outfit(size: size, weight: weight))
        default:
            return .custom(FontRegistration.resolvedOutfitFamily, size: size).weight(weight)
        }
    }
}

extension UIFont {
    static func outfit(size: CGFloat, weight: Font.Weight) -> UIFont {
        let wghtValue: CGFloat
        switch weight {
        case .ultraLight: wghtValue = 100
        case .thin:       wghtValue = 100
        case .light:      wghtValue = 300
        case .medium:     wghtValue = 500
        case .semibold:   wghtValue = 600
        case .bold:       wghtValue = 700
        case .heavy:      wghtValue = 800
        case .black:      wghtValue = 900
        default:          wghtValue = 400 // .regular
        }

        let descriptor = UIFontDescriptor(fontAttributes: [
            .family: FontRegistration.resolvedOutfitFamily,
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [
                2003265652: wghtValue  // 'wght' axis tag
            ]
        ])
        return UIFont(descriptor: descriptor, size: size)
    }
}

// MARK: - Font Registration

/// Runtime font registration. Bypasses the `Info.plist` / `UIAppFonts` path
/// entirely — we locate `Outfit-Variable.ttf` in the app bundle and register
/// it with CoreText ourselves. This is robust against Xcode build-setting
/// quirks (e.g. `GENERATE_INFOPLIST_FILE = YES` swallowing a loose
/// `Info.plist`) and against the font's name table exposing an unexpected
/// legacy family name (`Outfit Thin`) instead of `Outfit`.
///
/// Call `FontRegistration.register()` once at app launch, as early as
/// possible, before any SwiftUI view renders.
enum FontRegistration {
    /// The family name that `Font.custom(_:size:)` should pass in.
    /// Populated once at registration time based on what CoreText actually
    /// exposes for the registered file (typically "Outfit", but if the font
    /// registers under its legacy family "Outfit Thin" instead, we record that
    /// so `.outfit(size:)` still resolves).
    private(set) static var resolvedOutfitFamily: String = "Outfit"

    private static var didRegister = false

    static func register() {
        guard !didRegister else { return }
        didRegister = true

        let candidateNames = ["Outfit-Variable"] // extend if you ship more faces
        for resourceName in candidateNames {
            registerOne(resourceName: resourceName, ext: "ttf")
        }

        #if canImport(UIKit)
        // After registration, figure out which family CoreText actually
        // exposed. Prefer an exact "Outfit" match; otherwise fall back to
        // whatever "Outfit …" family appeared.
        let families = UIFont.familyNames
        if families.contains("Outfit") {
            resolvedOutfitFamily = "Outfit"
        } else if let first = families.first(where: { $0.localizedCaseInsensitiveContains("outfit") }) {
            resolvedOutfitFamily = first
        }
        #endif
    }

    private static func registerOne(resourceName: String, ext: String) {
        // Try both the bundle root and common subdirectories ("Fonts/").
        let candidateURLs: [URL] = [
            Bundle.main.url(forResource: resourceName, withExtension: ext),
            Bundle.main.url(forResource: resourceName, withExtension: ext, subdirectory: "Fonts"),
        ].compactMap { $0 }

        guard let url = candidateURLs.first else {
            print("[Fonts] ❌ \(resourceName).\(ext) not found in app bundle. Confirm it's in the target's Copy Bundle Resources.")
            return
        }

        var error: Unmanaged<CFError>?
        let ok = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)
        if ok {
            print("[Fonts] ✅ Registered \(url.lastPathComponent) at \(url.path)")
        } else {
            let cfError = error?.takeRetainedValue()
            // "Already registered" is a benign error if UIAppFonts already
            // registered the same file — treat it as success.
            let code = (cfError as Error?).map { ($0 as NSError).code } ?? -1
            if code == Int(CTFontManagerError.alreadyRegistered.rawValue) {
                print("[Fonts] ✅ \(url.lastPathComponent) already registered (via UIAppFonts) — no-op.")
            } else {
                print("[Fonts] ⚠️ CTFontManagerRegisterFontsForURL failed for \(url.lastPathComponent): \(String(describing: cfError))")
            }
        }
    }
}

// MARK: - Font Diagnostics

enum FontDiagnostics {
    /// Logs registered Outfit-family PostScript names to the Xcode console.
    /// Call once at app launch, after `FontRegistration.register()`.
    static func logRegisteredOutfitFonts() {
        #if canImport(UIKit)
        let families = UIFont.familyNames.sorted()
        let outfitFamilies = families.filter { $0.localizedCaseInsensitiveContains("outfit") }
        if outfitFamilies.isEmpty {
            print("[Fonts] ❌ No 'Outfit' family registered. Outfit-Variable.ttf is not reachable in the app bundle. Confirm the file is in the target's Copy Bundle Resources build phase.")
            return
        }
        for family in outfitFamilies {
            let names = UIFont.fontNames(forFamilyName: family)
            print("[Fonts] ✅ Family '\(family)' → PostScript names: \(names)")
        }
        print("[Fonts] Using family '\(FontRegistration.resolvedOutfitFamily)' for .outfit(…) calls.")
        #endif
    }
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
