import SwiftUI
import PhotosUI

struct SellView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var marketplaceVM: MarketplaceViewModel
    @Environment(\.colorScheme) var colorScheme

    @StateObject private var viewModel = CreateListingViewModel()

    var body: some View {
        let theme = themeManager.theme(for: colorScheme)

        NavigationStack {
            Group {
                if !authVM.isAuthenticated {
                    InlineLoginView(
                        icon: "tag",
                        title: "Sign in to sell",
                        subtitle: "Log in to create and manage your listings."
                    )
                } else if viewModel.isLoadingConfig {
                    Color.clear.overlay(ProgressView()).frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    formContent(theme: theme)
                }
            }
            .background(theme.colors.background.ignoresSafeArea())
            .navigationTitle("Sell")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if authVM.isAuthenticated {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Publish") {
                            Task { await viewModel.createListing() }
                        }
                        .font(.system(size: theme.typography.md, weight: .semibold))
                        .foregroundColor(viewModel.isValid ? theme.colors.primary : theme.colors.textSecondary)
                        .disabled(!viewModel.isValid || viewModel.isSubmitting)
                    }
                }
            }
            .task {
                if authVM.isAuthenticated {
                    await viewModel.loadConfig(currency: marketplaceVM.currency)
                }
            }
            .onChange(of: authVM.isAuthenticated) { authenticated in
                if authenticated {
                    Task { await viewModel.loadConfig(currency: marketplaceVM.currency) }
                }
            }
            .onChange(of: viewModel.selectedPhotos) { _ in
                Task { await viewModel.processSelectedPhotos() }
            }
            .onChange(of: viewModel.didCreate) { created in
                if created {
                    resetForm()
                }
            }
            .overlay {
                if viewModel.isSubmitting {
                    Color.black.opacity(0.3).ignoresSafeArea()
                    ProgressView("Publishing...")
                        .padding(theme.spacing.lg)
                        .background(theme.colors.surface)
                        .cornerRadius(theme.borderRadius.lg)
                }
            }
        }
    }

    private func resetForm() {
        viewModel.title = ""
        viewModel.description = ""
        viewModel.priceText = ""
        viewModel.tags = ""
        viewModel.selectedPhotos = []
        viewModel.imageData = []
        viewModel.selectedCategory1 = nil
        viewModel.selectedCategory2 = nil
        viewModel.selectedCategory3 = nil
        viewModel.customFieldValues = [:]
        viewModel.didCreate = false
        viewModel.error = nil
    }

    // MARK: - Form

    @ViewBuilder
    private func formContent(theme: AppTheme) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.lg) {
                // Success message
                if viewModel.didCreate {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(theme.colors.success)
                        Text("Listing published!")
                            .font(.system(size: theme.typography.sm, weight: .medium))
                            .foregroundColor(theme.colors.success)
                    }
                    .padding(theme.spacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.colors.success.opacity(0.1))
                    .cornerRadius(theme.borderRadius.md)
                }

                // Error
                if let error = viewModel.error {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(theme.colors.error)
                        Text(error)
                            .font(.system(size: theme.typography.sm))
                            .foregroundColor(theme.colors.error)
                    }
                    .padding(theme.spacing.md)
                    .background(theme.colors.error.opacity(0.1))
                    .cornerRadius(theme.borderRadius.md)
                }

                // Photos
                photosSection(theme: theme)

                // Title
                fieldSection("Title", required: true, theme: theme) {
                    TextField("What are you selling?", text: $viewModel.title)
                        .textFieldStyle(theme: theme)
                }

                // Description
                fieldSection("Description", required: true, theme: theme) {
                    ZStack(alignment: .topLeading) {
                        TextEditor(text: $viewModel.description)
                            .frame(minHeight: 100)
                            .padding(theme.spacing.xs)
                            .background(theme.colors.surface)
                            .cornerRadius(theme.borderRadius.md)
                            .overlay(
                                RoundedRectangle(cornerRadius: theme.borderRadius.md)
                                    .stroke(theme.colors.border, lineWidth: 1)
                            )
                        if viewModel.description.isEmpty {
                            Text("Describe your item...")
                                .font(.system(size: theme.typography.md))
                                .foregroundColor(theme.colors.textSecondary.opacity(0.5))
                                .padding(.horizontal, theme.spacing.sm + 4)
                                .padding(.vertical, theme.spacing.sm + 8)
                                .allowsHitTesting(false)
                        }
                    }
                }

                // Price
                fieldSection("Price (\(viewModel.currency))", required: true, theme: theme) {
                    TextField("0.00", text: $viewModel.priceText)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(theme: theme)
                }

                // Categories
                categoriesSection(theme: theme)

                // Custom fields
                if !viewModel.filteredListingFields.isEmpty {
                    dynamicFieldsSection(theme: theme)
                }

                // Tags
                fieldSection("Tags", required: false, theme: theme) {
                    TextField("golf, clubs, titleist", text: $viewModel.tags)
                        .textFieldStyle(theme: theme)
                    Text("Separate tags with commas")
                        .font(.system(size: theme.typography.xs))
                        .foregroundColor(theme.colors.textSecondary)
                }
            }
            .padding(theme.spacing.lg)
        }
    }

    // MARK: - Photos

    @ViewBuilder
    private func photosSection(theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            Text("Photos")
                .font(.system(size: theme.typography.sm, weight: .semibold))
                .foregroundColor(theme.colors.text)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: theme.spacing.sm) {
                    PhotosPicker(selection: $viewModel.selectedPhotos, maxSelectionCount: 5, matching: .images) {
                        VStack(spacing: theme.spacing.xs) {
                            Image(systemName: "plus.circle")
                                .font(.system(size: 24))
                            Text("Add Photos")
                                .font(.system(size: theme.typography.xs))
                        }
                        .foregroundColor(theme.colors.primary)
                        .frame(width: 80, height: 80)
                        .background(theme.colors.primary.opacity(0.1))
                        .cornerRadius(theme.borderRadius.md)
                    }

                    ForEach(Array(viewModel.imageData.enumerated()), id: \.offset) { _, item in
                        if let uiImage = UIImage(data: item.data) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 80, height: 80)
                                .cornerRadius(theme.borderRadius.md)
                                .clipped()
                        }
                    }
                }
            }
        }
    }

    // MARK: - Categories

    @ViewBuilder
    private func categoriesSection(theme: AppTheme) -> some View {
        if !viewModel.categories1.isEmpty {
            VStack(alignment: .leading, spacing: theme.spacing.sm) {
                Text("Category")
                    .font(.system(size: theme.typography.sm, weight: .semibold))
                    .foregroundColor(theme.colors.text)

                categoryPicker("Select category", items: viewModel.categories1, selection: viewModel.selectedCategory1, theme: theme) { cat in
                    Task { await viewModel.selectCategory1(cat) }
                }

                if !viewModel.categories2.isEmpty {
                    categoryPicker("Subcategory", items: viewModel.categories2, selection: viewModel.selectedCategory2, theme: theme) { cat in
                        Task { await viewModel.selectCategory2(cat) }
                    }
                }

                if !viewModel.categories3.isEmpty {
                    categoryPicker("Type", items: viewModel.categories3, selection: viewModel.selectedCategory3, theme: theme) { cat in
                        viewModel.selectedCategory3 = cat
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func categoryPicker(_ placeholder: String, items: [Category], selection: Category?, theme: AppTheme, onSelect: @escaping (Category?) -> Void) -> some View {
        Menu {
            Button("None") { onSelect(nil) }
            ForEach(items) { cat in
                Button(cat.label) { onSelect(cat) }
            }
        } label: {
            HStack {
                Text(selection?.label ?? placeholder)
                    .font(.system(size: theme.typography.md))
                    .foregroundColor(selection != nil ? theme.colors.text : theme.colors.textSecondary)
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.system(size: theme.typography.sm))
                    .foregroundColor(theme.colors.textSecondary)
            }
            .padding(theme.spacing.md)
            .background(theme.colors.surface)
            .cornerRadius(theme.borderRadius.md)
            .overlay(
                RoundedRectangle(cornerRadius: theme.borderRadius.md)
                    .stroke(theme.colors.border, lineWidth: 1)
            )
        }
    }

    // MARK: - Dynamic Fields

    @ViewBuilder
    private func dynamicFieldsSection(theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            Text("Details")
                .font(.system(size: theme.typography.sm, weight: .semibold))
                .foregroundColor(theme.colors.text)

            ForEach(viewModel.filteredListingFields) { field in
                dynamicField(field, theme: theme)
            }
        }
    }

    @ViewBuilder
    private func dynamicField(_ field: ListingField, theme: AppTheme) -> some View {
        let binding = Binding<String>(
            get: { viewModel.customFieldValues[field.name] ?? "" },
            set: { viewModel.customFieldValues[field.name] = $0 }
        )

        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 2) {
                Text(field.label)
                    .font(.system(size: theme.typography.sm, weight: .medium))
                    .foregroundColor(theme.colors.text)
                if field.isRequired {
                    Text("*")
                        .foregroundColor(theme.colors.error)
                }
            }

            switch field.type {
            case "select", "radio":
                Menu {
                    Button("None") { viewModel.customFieldValues[field.name] = "" }
                    ForEach(field.options ?? [], id: \.value) { option in
                        Button(option.label) {
                            viewModel.customFieldValues[field.name] = option.value
                        }
                    }
                } label: {
                    HStack {
                        let selected = field.options?.first { $0.value == binding.wrappedValue }
                        Text(selected?.label ?? field.placeholder ?? "Select...")
                            .font(.system(size: theme.typography.md))
                            .foregroundColor(selected != nil ? theme.colors.text : theme.colors.textSecondary)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .font(.system(size: theme.typography.sm))
                            .foregroundColor(theme.colors.textSecondary)
                    }
                    .padding(theme.spacing.md)
                    .background(theme.colors.surface)
                    .cornerRadius(theme.borderRadius.md)
                    .overlay(
                        RoundedRectangle(cornerRadius: theme.borderRadius.md)
                            .stroke(theme.colors.border, lineWidth: 1)
                    )
                }

            case "textarea":
                TextEditor(text: binding)
                    .frame(minHeight: 80)
                    .padding(theme.spacing.xs)
                    .background(theme.colors.surface)
                    .cornerRadius(theme.borderRadius.md)
                    .overlay(
                        RoundedRectangle(cornerRadius: theme.borderRadius.md)
                            .stroke(theme.colors.border, lineWidth: 1)
                    )

            case "number":
                TextField(field.placeholder ?? "0", text: binding)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(theme: theme)

            case "boolean":
                Toggle(isOn: Binding<Bool>(
                    get: { binding.wrappedValue == "true" },
                    set: { binding.wrappedValue = $0 ? "true" : "false" }
                )) {
                    EmptyView()
                }
                .tint(theme.colors.primary)

            case "checkbox":
                if let options = field.options {
                    let selectedValues = Set((binding.wrappedValue).components(separatedBy: ",").filter { !$0.isEmpty })
                    VStack(alignment: .leading, spacing: theme.spacing.xs) {
                        ForEach(options, id: \.value) { option in
                            Button {
                                var values = selectedValues
                                if values.contains(option.value) {
                                    values.remove(option.value)
                                } else {
                                    values.insert(option.value)
                                }
                                binding.wrappedValue = values.joined(separator: ",")
                            } label: {
                                HStack(spacing: theme.spacing.sm) {
                                    Image(systemName: selectedValues.contains(option.value) ? "checkmark.square.fill" : "square")
                                        .foregroundColor(selectedValues.contains(option.value) ? theme.colors.primary : theme.colors.textSecondary)
                                    Text(option.label)
                                        .font(.system(size: theme.typography.sm))
                                        .foregroundColor(theme.colors.text)
                                }
                            }
                        }
                    }
                }

            default:
                TextField(field.placeholder ?? "", text: binding)
                    .textFieldStyle(theme: theme)
            }

            if let err = viewModel.validationError(for: field), !binding.wrappedValue.isEmpty {
                Text(err)
                    .font(.system(size: theme.typography.xs))
                    .foregroundColor(theme.colors.error)
            }

            if let help = field.helpText, !help.isEmpty {
                Text(help)
                    .font(.system(size: theme.typography.xs))
                    .foregroundColor(theme.colors.textSecondary)
            }
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private func fieldSection(_ label: String, required: Bool, theme: AppTheme, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.xs) {
            HStack(spacing: 2) {
                Text(label)
                    .font(.system(size: theme.typography.sm, weight: .semibold))
                    .foregroundColor(theme.colors.text)
                if required {
                    Text("*")
                        .foregroundColor(theme.colors.error)
                }
            }
            content()
        }
    }
}

// MARK: - Themed TextField Style

private extension View {
    func textFieldStyle(theme: AppTheme) -> some View {
        self
            .font(.system(size: theme.typography.md))
            .padding(theme.spacing.md)
            .background(theme.colors.surface)
            .cornerRadius(theme.borderRadius.md)
            .overlay(
                RoundedRectangle(cornerRadius: theme.borderRadius.md)
                    .stroke(theme.colors.border, lineWidth: 1)
            )
    }
}
