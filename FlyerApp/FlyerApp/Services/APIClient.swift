import Foundation

enum HTTPMethod: String {
    case GET, POST, PUT, DELETE, PATCH
}

enum APIError: LocalizedError {
    case invalidURL
    case unauthorized
    case serverError(Int, String?)
    case decodingError(Error)
    case networkError(Error)
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .unauthorized: return "Unauthorized"
        case .serverError(let code, let msg): return msg ?? "Server error (\(code))"
        case .decodingError(let err): return "Decoding error: \(err.localizedDescription)"
        case .networkError(let err): return err.localizedDescription
        case .unknown(let msg): return msg
        }
    }
}

final class APIClient: @unchecked Sendable {
    static let shared = APIClient()

    private let session: URLSession
    private let baseURL: String
    private let marketplaceId: String
    private let lock = NSLock()
    private var _authToken: String?
    private var _refreshToken: String?
    private var isRefreshing = false

    var authToken: String? {
        lock.lock()
        defer { lock.unlock() }
        return _authToken
    }

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = AppConfig.requestTimeout
        self.session = URLSession(configuration: config)
        self.baseURL = AppConfig.apiBaseURL
        self.marketplaceId = AppConfig.marketplaceId

        // Restore tokens from Keychain
        self._authToken = KeychainService.loadString(key: KeychainService.Keys.authToken)
        self._refreshToken = KeychainService.loadString(key: KeychainService.Keys.refreshToken)
    }

    func setTokens(access: String?, refresh: String?) {
        lock.lock()
        _authToken = access
        _refreshToken = refresh
        lock.unlock()

        if let access = access {
            KeychainService.save(key: KeychainService.Keys.authToken, string: access)
        } else {
            KeychainService.delete(key: KeychainService.Keys.authToken)
        }
        if let refresh = refresh {
            KeychainService.save(key: KeychainService.Keys.refreshToken, string: refresh)
        } else {
            KeychainService.delete(key: KeychainService.Keys.refreshToken)
        }
    }

    func clearTokens() {
        setTokens(access: nil, refresh: nil)
        KeychainService.clearAll()
    }

    // MARK: - Core Request

    func request<T: Decodable>(
        _ method: HTTPMethod,
        path: String,
        body: (any Encodable)? = nil,
        queryParams: [String: String]? = nil,
        includeMarketplaceId: Bool = true,
        isRetry: Bool = false
    ) async throws -> T {
        var urlString = baseURL.hasSuffix("/") ? baseURL + path : baseURL + "/" + path

        // Build query parameters
        var allParams = queryParams ?? [:]
        if includeMarketplaceId && (method == .GET || method == .DELETE) {
            allParams["marketplaceId"] = marketplaceId
        }
        if !allParams.isEmpty {
            var components = URLComponents(string: urlString)
            components?.queryItems = allParams.map { URLQueryItem(name: $0.key, value: $0.value) }
            urlString = components?.url?.absoluteString ?? urlString
        }

        guard let url = URL(string: urlString) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        if let token = authToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        // Build body
        if let body = body {
            if includeMarketplaceId && (method == .POST || method == .PUT || method == .PATCH) {
                // Inject marketplaceId into body
                let encoder = JSONEncoder()
                let bodyData = try encoder.encode(body)
                if var dict = try JSONSerialization.jsonObject(with: bodyData) as? [String: Any] {
                    dict["marketplaceId"] = marketplaceId
                    request.httpBody = try JSONSerialization.data(withJSONObject: dict)
                } else {
                    request.httpBody = bodyData
                }
            } else {
                request.httpBody = try JSONEncoder().encode(body)
            }
        } else if includeMarketplaceId && (method == .POST || method == .PUT || method == .PATCH) {
            let dict: [String: String] = ["marketplaceId": marketplaceId]
            request.httpBody = try JSONSerialization.data(withJSONObject: dict)
        }

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.unknown("Invalid response")
        }

        // Handle 401 - try token refresh
        if httpResponse.statusCode == 401 && !isRetry && !path.contains("auth/refresh") && !path.contains("auth/login") {
            let refreshed = await refreshAccessToken()
            if refreshed {
                return try await self.request(method, path: path, body: body, queryParams: queryParams, includeMarketplaceId: includeMarketplaceId, isRetry: true)
            }
            throw APIError.unauthorized
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            let errorMsg = String(data: data, encoding: .utf8)
            throw APIError.serverError(httpResponse.statusCode, errorMsg)
        }

        do {
            let decoder = JSONDecoder()
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }

    // MARK: - Convenience Methods

    func get<T: Decodable>(path: String, params: [String: String]? = nil) async throws -> T {
        try await request(.GET, path: path, queryParams: params)
    }

    func post<T: Decodable>(path: String, body: (any Encodable)? = nil) async throws -> T {
        try await request(.POST, path: path, body: body)
    }

    func put<T: Decodable>(path: String, body: (any Encodable)? = nil) async throws -> T {
        try await request(.PUT, path: path, body: body)
    }

    func delete<T: Decodable>(path: String) async throws -> T {
        try await request(.DELETE, path: path)
    }

    // MARK: - Token Refresh

    private func refreshAccessToken() async -> Bool {
        lock.lock()
        guard !isRefreshing else {
            lock.unlock()
            return false
        }
        let currentRefresh = _refreshToken
        isRefreshing = true
        lock.unlock()

        defer {
            lock.lock()
            isRefreshing = false
            lock.unlock()
        }

        guard let refreshToken = currentRefresh else { return false }

        do {
            let body = RefreshRequest(refreshToken: refreshToken)
            let response: RefreshResponse = try await request(.POST, path: "auth/refresh", body: body, includeMarketplaceId: true, isRetry: true)
            if let newAccess = response.accessToken {
                setTokens(access: newAccess, refresh: response.refresh ?? refreshToken)
                return true
            }
        } catch {
            // Refresh failed
        }
        return false
    }
}
