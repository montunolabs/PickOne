import SwiftUI

/// The first onboarding step: the best-known services, and a search for the rest.
@MainActor
struct StreamingServiceSelectionView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let model: StreamingServicesViewModel
    let region: ViewingRegion
    let selectedServices: [StreamingService]
    let isSaving: Bool
    let imagePipeline: ImagePipeline
    let selectRegion: (ViewingRegion) -> Void
    let toggle: (StreamingService) -> Void
    let continueAction: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                regionLink
                StreamingServicesContent(model: model, region: region) { catalog in
                    services(catalog)
                }
                if dynamicTypeSize.isAccessibilitySize {
                    continueButton
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .safeAreaInset(edge: .bottom) {
            // At the largest text sizes a fixed button would cover the
            // services, so it scrolls with them instead.
            if !dynamicTypeSize.isAccessibilitySize {
                continueButton
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Color(.systemGroupedBackground))
            }
        }
        .background(Color(.systemGroupedBackground))
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    private func services(_ catalog: StreamingServiceCatalog) -> some View {
        VStack(spacing: 16) {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(highlighted(in: catalog), id: \.providerID) { service in
                    card(service)
                }
            }
            if !catalog.others.isEmpty {
                allServicesLink(catalog)
            }
        }
    }

    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: 12, alignment: .top),
            count: dynamicTypeSize.isAccessibilitySize ? 1 : 2
        )
    }

    /// A service chosen from the full list joins the best-known ones, so the
    /// viewer sees the whole selection before continuing.
    private func highlighted(in catalog: StreamingServiceCatalog) -> [StreamingService] {
        let featured = Set(catalog.featured.map(\.providerID))
        return catalog.featured + selectedServices.filter { !featured.contains($0.providerID) }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Where do you watch movies?")
                .font(.system(.title, design: .serif, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Text("""
            Choose your country and the services you use, paid or free. \
            We only recommend what you can watch without paying extra.
            """)
            .foregroundStyle(.secondary)
        }
    }

    /// Shown even when the services cannot be loaded, so a wrong country can
    /// always be corrected.
    private var regionLink: some View {
        NavigationLink {
            ViewingRegionListView(selection: region, select: selectRegion)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "globe").foregroundStyle(.tint)
                Text(verbatim: region.localizedName).foregroundStyle(Color.primary)
                Spacer()
                if dynamicTypeSize.isAccessibilitySize {
                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                } else {
                    Text("Change").foregroundStyle(.tint)
                }
            }
            .linkCard()
        }
        .buttonStyle(.plain)
        .disabled(isSaving)
        .accessibilityLabel("Country")
        .accessibilityValue(Text(verbatim: region.localizedName))
        .accessibilityIdentifier("viewing-region")
    }

    private func card(_ service: StreamingService) -> some View {
        let isSelected = isSelected(service)
        return Button {
            toggle(service)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    StreamingServiceLogo(service: service, imagePipeline: imagePipeline)
                    Spacer()
                    SelectionMark(isSelected: isSelected)
                }
                Text(verbatim: service.displayName)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(Color.primary)
                    .multilineTextAlignment(.leading)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
            .overlay {
                RoundedRectangle(cornerRadius: 24)
                    .strokeBorder(.tint, lineWidth: 2)
                    .opacity(isSelected ? 1 : 0)
            }
            .contentShape(.rect(cornerRadius: 24))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: service.displayName))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("streaming-service-\(service.providerID)")
    }

    private func allServicesLink(_ catalog: StreamingServiceCatalog) -> some View {
        NavigationLink {
            AllStreamingServicesView(
                services: catalog.services,
                selectedProviderIDs: Set(selectedServices.map(\.providerID)),
                imagePipeline: imagePipeline,
                toggle: toggle
            )
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass").foregroundStyle(.tint)
                Text("Find another service").foregroundStyle(Color.primary)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            .linkCard()
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("all-streaming-services")
    }

    private var continueButton: some View {
        Button(action: continueAction) {
            Text("Continue")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .disabled(selectedServices.isEmpty || isSaving)
    }

    private func isSelected(_ service: StreamingService) -> Bool {
        selectedServices.contains { $0.providerID == service.providerID }
    }
}

private extension View {
    func linkCard() -> some View {
        font(.callout.weight(.semibold))
            .padding(.horizontal, 16)
            .frame(minHeight: 52)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
            .contentShape(.rect(cornerRadius: 24))
    }
}

@MainActor
private struct AllStreamingServicesView: View {
    let services: [StreamingService]
    let selectedProviderIDs: Set<Int>
    let imagePipeline: ImagePipeline
    let toggle: (StreamingService) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        List {
            StreamingServiceRows(
                services: services,
                query: query,
                selectedProviderIDs: selectedProviderIDs,
                imagePipeline: imagePipeline,
                toggle: toggle
            )
        }
        .navigationTitle("Services")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text("Find a service")
        )
        .autocorrectionDisabled()
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                Text("Services chosen: \(selectedProviderIDs.count)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button { dismiss() } label: {
                    Text("Done").font(.headline).frame(maxWidth: .infinity)
                }
                .primaryAction()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color(.systemGroupedBackground))
        }
    }
}
