import SwiftUI

enum ThemeMode: String {
    case light, dark, system
}

class ThemeManager: ObservableObject {
    @Published var mode: ThemeMode {
        didSet {
            UserDefaults.standard.set(mode.rawValue, forKey: "theme_mode")
        }
    }
    @Published private var primaryColor: Color?
    @Published private var secondaryColor: Color?

    init() {
        let saved = UserDefaults.standard.string(forKey: "theme_mode") ?? "system"
        self.mode = ThemeMode(rawValue: saved) ?? .system
    }

    func applyMarketplaceTheme(primaryHex: String?, secondaryHex: String?) {
        if let hex = primaryHex, !hex.isEmpty {
            primaryColor = Color(hex: hex)
        }
        if let hex = secondaryHex, !hex.isEmpty {
            secondaryColor = Color(hex: hex)
        }
    }

    func theme(for colorScheme: ColorScheme) -> AppTheme {
        var base: AppTheme
        switch mode {
        case .light:
            base = .defaultLight
        case .dark:
            base = .defaultDark
        case .system:
            base = colorScheme == .dark ? .defaultDark : .defaultLight
        }

        if let primary = primaryColor {
            base.colors.primary = primary
        }
        if let secondary = secondaryColor {
            base.colors.secondary = secondary
        }

        return base
    }

    var preferredColorScheme: ColorScheme? {
        switch mode {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }
}
