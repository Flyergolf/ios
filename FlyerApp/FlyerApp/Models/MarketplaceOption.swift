import Foundation

struct MarketplaceOption: Codable {
    let key: String
    let value: AnyCodableValue
    var description: String?
    var category: String?
    var isPublic: Bool?
    var isEditable: Bool?
    var dataType: String?

    var stringValue: String? {
        if case .string(let s) = value { return s }
        return nil
    }

    var boolValue: Bool? {
        if case .bool(let b) = value { return b }
        return nil
    }

    var dictValue: [String: AnyCodableValue]? {
        if case .dictionary(let d) = value { return d }
        return nil
    }
}

struct MarketplaceOptionsResponse: Codable {
    let options: [MarketplaceOption]
}

enum AnyCodableValue: Codable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case array([AnyCodableValue])
    case dictionary([String: AnyCodableValue])
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let b = try? container.decode(Bool.self) {
            self = .bool(b)
        } else if let i = try? container.decode(Int.self) {
            self = .int(i)
        } else if let d = try? container.decode(Double.self) {
            self = .double(d)
        } else if let s = try? container.decode(String.self) {
            self = .string(s)
        } else if let arr = try? container.decode([AnyCodableValue].self) {
            self = .array(arr)
        } else if let dict = try? container.decode([String: AnyCodableValue].self) {
            self = .dictionary(dict)
        } else {
            self = .null
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let s): try container.encode(s)
        case .int(let i): try container.encode(i)
        case .double(let d): try container.encode(d)
        case .bool(let b): try container.encode(b)
        case .array(let a): try container.encode(a)
        case .dictionary(let d): try container.encode(d)
        case .null: try container.encodeNil()
        }
    }
}
