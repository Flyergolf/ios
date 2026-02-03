import Foundation

enum CurrencyFormatting {
    /// Marketplace default currency, set from API config on launch
    static var marketplaceCurrency: String = "USD"

    static func format(amount: Double, currency: String? = nil) -> String {
        let code = currency ?? marketplaceCurrency
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.string(from: NSNumber(value: amount)) ?? "\(code) \(amount)"
    }
}
