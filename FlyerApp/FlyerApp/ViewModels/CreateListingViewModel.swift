import Foundation
import SwiftUI
import PhotosUI

@MainActor
class CreateListingViewModel: ObservableObject {
    // Form fields
    @Published var title = ""
    @Published var description = ""
    @Published var priceText = ""
    @Published var tags = ""

    // Categories
    @Published var categories1: [Category] = []
    @Published var categories2: [Category] = []
    @Published var categories3: [Category] = []
    @Published var selectedCategory1: Category?
    @Published var selectedCategory2: Category?
    @Published var selectedCategory3: Category?

    // Custom fields
    @Published var listingFields: [ListingField] = []
    @Published var customFieldValues: [String: String] = [:]

    // Images
    @Published var selectedPhotos: [PhotosPickerItem] = []
    @Published var imageData: [(data: Data, filename: String)] = []

    // State
    @Published var isLoadingConfig = false
    @Published var isSubmitting = false
    @Published var error: String?
    @Published var didCreate = false

    var currency: String = "USD"

    var isValid: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty &&
        !description.trimmingCharacters(in: .whitespaces).isEmpty &&
        price != nil
    }

    var price: Double? {
        Double(priceText)
    }

    // Fields filtered by selected category
    var filteredListingFields: [ListingField] {
        guard let cat = selectedCategory1 ?? selectedCategory2 else {
            // No category selected — show only the general fields
            return listingFields.filter { generalFieldNames.contains($0.name) }
        }

        let value = (selectedCategory2?.value ?? cat.value).lowercased()

        let relevant: Set<String>
        switch value {
        case "club", "clubs":
            relevant = generalFieldNames.union(clubFieldNames)
        case "balls", "ball":
            relevant = generalFieldNames.union(ballFieldNames)
        case "bags", "bag":
            relevant = generalFieldNames.union(bagFieldNames)
        case "clothing", "clothes", "apparel":
            relevant = generalFieldNames.union(clothingFieldNames)
        case "shoes", "footwear", "trainers", "football-boots":
            relevant = generalFieldNames.union(shoeFieldNames)
        case "accessories", "accessory":
            relevant = generalFieldNames.union(accessoryFieldNames)
        default:
            return listingFields.filter { generalFieldNames.contains($0.name) }
        }

        return listingFields.filter { relevant.contains($0.name) }
    }

    private let generalFieldNames: Set<String> = ["brand", "weight"]
    private let clubFieldNames: Set<String> = [
        "club", "head_condition", "shaft_condition", "grip_condition",
        "dexterity", "year", "m_f", "shaft_material", "flex",
        "grip_size", "length", "lie_angle"
    ]
    private let ballFieldNames: Set<String> = ["grade", "ball_brand", "ball_model", "ball_colour"]
    private let bagFieldNames: Set<String> = ["bag_brand"]
    private let clothingFieldNames: Set<String> = ["clothing_size", "clothing_type", "clothing_brand", "m_f"]
    private let shoeFieldNames: Set<String> = ["spikes", "shoe_size", "m_f"]
    private let accessoryFieldNames: Set<String> = ["accessory_type"]

    // MARK: - Load Config

    func loadConfig(currency: String) async {
        self.currency = currency
        isLoadingConfig = true
        error = nil

        async let categoriesTask = ListingsService.shared.getCategories(level: 1)
        async let fieldsTask = ListingsService.shared.getListingFields()

        do {
            let (cats, fields) = try await (categoriesTask, fieldsTask)
            categories1 = cats
            listingFields = fields.sorted { ($0.order ?? 999) < ($1.order ?? 999) }

            // Set default values
            for field in listingFields {
                if let defaultVal = field.defaultValue, !defaultVal.isEmpty {
                    customFieldValues[field.name] = defaultVal
                }
            }
        } catch {
            self.error = error.localizedDescription
        }

        isLoadingConfig = false
    }

    // MARK: - Category Selection

    func selectCategory1(_ category: Category?) async {
        selectedCategory1 = category
        selectedCategory2 = nil
        selectedCategory3 = nil
        categories2 = []
        categories3 = []

        guard let cat = category else { return }
        do {
            categories2 = try await ListingsService.shared.getCategories(parentId: cat.categoryId, level: 2)
        } catch {}
    }

    func selectCategory2(_ category: Category?) async {
        selectedCategory2 = category
        selectedCategory3 = nil
        categories3 = []

        guard let cat = category else { return }
        do {
            categories3 = try await ListingsService.shared.getCategories(parentId: cat.categoryId, level: 3)
        } catch {}
    }

    // MARK: - Images

    func processSelectedPhotos() async {
        var results: [(data: Data, filename: String)] = []
        for (index, item) in selectedPhotos.enumerated() {
            if let data = try? await item.loadTransferable(type: Data.self) {
                results.append((data: data, filename: "photo_\(index).jpg"))
            }
        }
        imageData = results
    }

    // MARK: - Submit

    func createListing() async {
        guard isValid, let price = price else {
            error = "Please fill in all required fields"
            return
        }

        isSubmitting = true
        error = nil

        // Build category IDs
        var categoryIds: CategoryIds?
        if selectedCategory1 != nil {
            categoryIds = CategoryIds(
                level1: selectedCategory1?.categoryId,
                level2: selectedCategory2?.categoryId,
                level3: selectedCategory3?.categoryId
            )
        }

        // Build tags
        let tagList: [String]? = {
            let trimmed = tags.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { return nil }
            return trimmed.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        }()

        // Build custom fields (only non-empty)
        let fields: [String: String]? = {
            let nonEmpty = customFieldValues.filter { !$0.value.isEmpty }
            return nonEmpty.isEmpty ? nil : nonEmpty
        }()

        // Build images
        var images: [ImageUpload]?
        if !imageData.isEmpty {
            images = imageData.map { item in
                ImageUpload(
                    data: item.data.base64EncodedString(),
                    contentType: "image/jpeg",
                    filename: item.filename,
                    size: item.data.count
                )
            }
        }

        // API expects price in minor units (pence/cents)
        let body = CreateListingBody(
            title: title.trimmingCharacters(in: .whitespaces),
            description: description.trimmingCharacters(in: .whitespaces),
            price: price * 100,
            currency: currency,
            categoryIds: categoryIds,
            customFields: fields,
            tags: tagList,
            status: "published",
            images: images
        )

        do {
            let response = try await ListingsService.shared.createListing(body: body)
            if response.success {
                didCreate = true
            } else {
                self.error = response.message ?? "Failed to create listing"
            }
        } catch {
            self.error = error.localizedDescription
        }

        isSubmitting = false
    }

    // MARK: - Validation helpers

    func validationError(for field: ListingField) -> String? {
        let value = customFieldValues[field.name] ?? ""

        if field.isRequired && value.trimmingCharacters(in: .whitespaces).isEmpty {
            return "\(field.label) is required"
        }

        if !value.isEmpty, let validation = field.validation {
            if field.type == "number", let num = Double(value) {
                if let min = validation.min, num < min {
                    return "\(field.label) must be at least \(Int(min))"
                }
                if let max = validation.max, num > max {
                    return "\(field.label) must be at most \(Int(max))"
                }
            }
            if field.type == "text" || field.type == "textarea" {
                if let min = validation.min, Double(value.count) < min {
                    return "\(field.label) must be at least \(Int(min)) characters"
                }
                if let max = validation.max, Double(value.count) > max {
                    return "\(field.label) must be at most \(Int(max)) characters"
                }
            }
        }

        return nil
    }
}
