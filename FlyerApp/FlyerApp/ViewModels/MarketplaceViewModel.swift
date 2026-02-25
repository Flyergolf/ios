import Foundation

// MARK: - Homepage Section Config

struct HomepageSectionConfig: Identifiable {
    let id: String
    let name: String
    let type: String
    let title: String?
    let subtitle: String?
    let conditional: String?

    static func parseSections(from value: AnyCodableValue) -> [HomepageSectionConfig] {
        guard case .dictionary(let root) = value,
              case .dictionary(let components) = root["components"],
              case .dictionary(let mainContent) = components["mainContent"],
              case .array(let sectionItems) = mainContent["sections"]
        else { return [] }

        var sections: [HomepageSectionConfig] = []

        for (index, sectionItem) in sectionItems.enumerated() {
            guard case .dictionary(let section) = sectionItem else { continue }

            let name = extractString(section["name"]) ?? "section_\(index)"
            let sectionType = extractString(section["type"]) ?? "unknown"
            let title = extractString(section["title"])
            let subtitle = extractString(section["subtitle"])
            let conditional = extractString(section["conditional"])

            sections.append(HomepageSectionConfig(
                id: "section_\(index)_\(name)",
                name: name,
                type: sectionType,
                title: title,
                subtitle: subtitle,
                conditional: conditional
            ))
        }

        return sections
    }

    private static func extractString(_ value: AnyCodableValue?) -> String? {
        guard let value = value, case .string(let s) = value else { return nil }
        return s
    }
}

@MainActor
class MarketplaceViewModel: ObservableObject {
    @Published var options: [String: MarketplaceOption] = [:]
    @Published var isLoading = true
    @Published var error: String?
    @Published var featureFlags: [String: Bool] = [:]
    @Published var logoUrl: String?
    @Published var currency: String = "USD"
    @Published var themePrimaryColor: String?
    @Published var themeSecondaryColor: String?
    @Published var homepageSections: [HomepageSectionConfig] = []
    @Published var stripePublishableKey: String?

    func loadOptions() async {
        do {
            let optionsList = try await MarketplaceService.shared.getOptions()
            var optionsMap: [String: MarketplaceOption] = [:]
            for option in optionsList {
                optionsMap[option.key] = option
            }
            self.options = optionsMap

            // Extract feature flags
            if let flagsOption = optionsMap["feature_flags"], let dict = flagsOption.dictValue {
                var flags: [String: Bool] = [:]
                for (key, value) in dict {
                    if case .bool(let b) = value { flags[key] = b }
                }
                self.featureFlags = flags
            }

            // Extract logo
            if let logoOption = optionsMap["logo_url"] {
                self.logoUrl = logoOption.stringValue
            }

            // Extract currency
            if let currencyOption = optionsMap["currency"] {
                let curr = currencyOption.stringValue ?? "USD"
                self.currency = curr
                CurrencyFormatting.marketplaceCurrency = curr
            }

            // Extract theme settings
            if let themeOption = optionsMap["theme_settings"], let dict = themeOption.dictValue {
                if case .string(let hex) = dict["primaryColor"] {
                    self.themePrimaryColor = hex
                }
                if case .string(let hex) = dict["secondaryColor"] {
                    self.themeSecondaryColor = hex
                }
            }

            // Extract homepage config sections
            if let homepageOption = optionsMap["homepage_config"] {
                self.homepageSections = HomepageSectionConfig.parseSections(from: homepageOption.value)
            }

            // Fetch client config (Stripe publishable key)
            if let configResponse = try? await MarketplaceService.shared.getClientConfig() {
                self.stripePublishableKey = configResponse.config.stripePublishableKey
            }

        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    func isFeatureEnabled(_ name: String) -> Bool {
        featureFlags[name] ?? false
    }

    func getOption(_ key: String) -> MarketplaceOption? {
        options[key]
    }
}
