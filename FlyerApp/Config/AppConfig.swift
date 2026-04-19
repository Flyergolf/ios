import Foundation

enum AppConfig {
    static let apiBaseURL = "https://marketplace-api-production-7551.up.railway.app"
    static let marketplaceId = "mp_c71a8f07-84cb-49b7-a0c7-4004ce233494"
    static let requestTimeout: TimeInterval = 15
    static let stripePublishableKey = "pk_test_placeholder" // TODO: Replace with real Stripe publishable key
    static let defaultShippingWeight: Double = 0.5
}
