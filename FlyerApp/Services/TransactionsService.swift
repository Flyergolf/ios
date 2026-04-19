import Foundation

class TransactionsService {
    static let shared = TransactionsService()
    private let client = APIClient.shared

    func getTransactions(userId: String? = nil, type: String? = nil) async throws -> [Transaction] {
        var params: [String: String] = [:]
        if let userId = userId { params["userId"] = userId }
        if let type = type { params["type"] = type }

        let response: TransactionsResponse = try await client.get(path: "transactions", params: params)
        return response.transactions
    }

    func getTransaction(id: String) async throws -> Transaction {
        try await client.get(path: "transactions/\(id)")
    }

    func getPurchases(userId: String) async throws -> [Transaction] {
        try await getTransactions(userId: userId, type: "purchase")
    }

    func getSales(userId: String) async throws -> [Transaction] {
        try await getTransactions(userId: userId, type: "sale")
    }
}
