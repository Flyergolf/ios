import Foundation

@MainActor
class AddressViewModel: ObservableObject {
    let addressType: AddressType

    @Published var line1 = ""
    @Published var line2 = ""
    @Published var city = ""
    @Published var state = ""
    @Published var postalCode = ""
    @Published var country = ""

    @Published var isLoading = false
    @Published var isSaving = false
    @Published var error: String?
    @Published var didSave = false

    var isValid: Bool {
        !line1.trimmingCharacters(in: .whitespaces).isEmpty &&
        !city.trimmingCharacters(in: .whitespaces).isEmpty &&
        !postalCode.trimmingCharacters(in: .whitespaces).isEmpty &&
        !country.trimmingCharacters(in: .whitespaces).isEmpty
    }

    init(type: AddressType) {
        self.addressType = type
    }

    // MARK: - Load

    func loadAddress(userId: String) async {
        isLoading = true
        error = nil

        do {
            let profile = try await UserService.shared.getUserProfile(userId: userId)
            if let address = profile.address(for: addressType) {
                line1 = address.line1
                line2 = address.line2
                city = address.city
                state = address.state
                postalCode = address.postalCode
                country = address.country
            }
        } catch {
            // No existing address is fine — just show empty form
        }

        isLoading = false
    }

    // MARK: - Save

    func saveAddress(userId: String) async {
        guard isValid else {
            error = "Please fill in all required fields"
            return
        }

        isSaving = true
        error = nil

        let address = Address(
            line1: line1.trimmingCharacters(in: .whitespaces),
            line2: line2.trimmingCharacters(in: .whitespaces),
            city: city.trimmingCharacters(in: .whitespaces),
            state: state.trimmingCharacters(in: .whitespaces),
            postalCode: postalCode.trimmingCharacters(in: .whitespaces),
            country: country.trimmingCharacters(in: .whitespaces)
        )

        do {
            let response = try await UserService.shared.updateAddress(
                userId: userId,
                type: addressType,
                address: address
            )
            if response.success {
                didSave = true
            } else {
                self.error = response.message ?? "Failed to save address"
            }
        } catch {
            self.error = error.localizedDescription
        }

        isSaving = false
    }
}
