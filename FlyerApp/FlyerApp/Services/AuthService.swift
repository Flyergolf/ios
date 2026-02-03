import Foundation

class AuthService {
    static let shared = AuthService()
    private let client = APIClient.shared

    func login(email: String, password: String) async throws -> LoginResponse {
        let body = LoginRequest(email: email, password: password, marketplaceId: AppConfig.marketplaceId)
        let response: LoginResponse = try await client.request(.POST, path: "auth/login", body: body, includeMarketplaceId: false)

        if let token = response.accessToken, let refresh = response.refresh {
            client.setTokens(access: token, refresh: refresh)
        }

        if let user = response.user, let data = try? JSONEncoder().encode(user) {
            KeychainService.save(key: KeychainService.Keys.userData, data: data)
        }

        return response
    }

    func logout() async {
        do {
            let _: EmptyResponse = try await client.post(path: "auth/logout")
        } catch {
            // Ignore logout errors
        }
        client.clearTokens()
    }

    func getMe() async throws -> User {
        let response: MeResponse = try await client.get(path: "auth/me")
        if let data = try? JSONEncoder().encode(response.user) {
            KeychainService.save(key: KeychainService.Keys.userData, data: data)
        }
        return response.user
    }

    func restoreSession() async -> (user: User, token: String)? {
        guard let token = client.authToken else { return nil }

        do {
            let user = try await getMe()
            return (user, token)
        } catch {
            // Try cached user data
            if let data = KeychainService.load(key: KeychainService.Keys.userData),
               let user = try? JSONDecoder().decode(User.self, from: data) {
                return (user, token)
            }
            client.clearTokens()
            return nil
        }
    }
}

struct EmptyResponse: Codable {}
