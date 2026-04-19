import Foundation

struct LoginRequest: Codable {
    let email: String
    let password: String
    let marketplaceId: String
}

struct LoginResponse: Codable {
    let user: User?
    var token: String?
    var refreshToken: String?
    var tokens: TokenPair?
    var success: Bool?
    var message: String?

    var accessToken: String? {
        token ?? tokens?.accessToken
    }

    var refresh: String? {
        refreshToken ?? tokens?.refreshToken
    }
}

struct TokenPair: Codable {
    let accessToken: String
    let refreshToken: String
}

struct RefreshRequest: Codable {
    let refreshToken: String
}

struct RefreshResponse: Codable {
    var token: String?
    var refreshToken: String?
    var tokens: TokenPair?
    var success: Bool?

    var accessToken: String? {
        token ?? tokens?.accessToken
    }

    var refresh: String? {
        refreshToken ?? tokens?.refreshToken
    }
}

struct MeResponse: Codable {
    let user: User
}
