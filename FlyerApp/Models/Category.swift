import Foundation

struct Category: Codable, Identifiable, Hashable {
    let categoryId: String
    let marketplaceId: String
    let label: String
    let value: String
    var parentId: String?
    let level: Int
    var order: Int?
    var icon: String?
    var description: String?
    var isActive: Bool?

    var id: String { categoryId }
}

struct CategoriesResponse: Codable {
    let categories: [Category]
    var count: Int?
}

struct ListingField: Codable, Identifiable {
    let fieldId: String
    let marketplaceId: String
    let label: String
    let name: String
    let type: String
    var options: [FieldOption]?
    var required: Bool?
    var placeholder: String?
    var helpText: String?
    var defaultValue: String?
    var validation: FieldValidation?
    var order: Int?
    var isActive: Bool?

    var id: String { fieldId }

    var isRequired: Bool { required ?? false }
}

struct FieldOption: Codable, Hashable {
    let label: String
    let value: String
}

struct FieldValidation: Codable {
    var min: Double?
    var max: Double?
    var pattern: String?
}

struct ListingFieldsResponse: Codable {
    let fields: [ListingField]
    var count: Int?
}
