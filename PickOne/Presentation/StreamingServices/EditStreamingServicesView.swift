import SwiftUI

@MainActor
struct EditStreamingServicesView: View {
    @Environment(\.dismiss) private var dismiss
    let profileModel: ViewerProfileViewModel
    let model: StreamingServicesViewModel
    let imagePipeline: ImagePipeline
    @State private var selectedServices: [StreamingService]
    @State private var region: ViewingRegion
    @State private var query = ""

    init(
        profileModel: ViewerProfileViewModel,
        model: StreamingServicesViewModel,
        imagePipeline: ImagePipeline
    ) {
        self.profileModel = profileModel
        self.model = model
        self.imagePipeline = imagePipeline
        _region = State(initialValue: profileModel.activeProfile?.region ?? .spain)
        _selectedServices = State(initialValue: profileModel.activeProfile?.selectedServices ?? [])
    }

    var body: some View {
        List {
            Section {
                NavigationLink {
                    ViewingRegionListView(selection: region) { region = $0 }
                } label: {
                    LabeledContent("Country") { Text(verbatim: region.localizedName) }
                }
                .accessibilityIdentifier("viewing-region")
            }
            services
        }
        .searchable(
            text: $query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text("Find a service")
        )
        .autocorrectionDisabled()
        .task(id: region) { await model.load(region: region) }
        .navigationTitle("Country and services")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    Task {
                        if await profileModel.updateServices(selectionInRegion, region: region) {
                            dismiss()
                        }
                    }
                }
                .disabled(selectionInRegion.isEmpty || profileModel.isSaving)
            }
        }
    }

    @ViewBuilder
    private var services: some View {
        switch model.state {
            case .loading:
                ProgressView("Loading services…").frame(maxWidth: .infinity)
            case .failed:
                Section {
                    Button("Try again") {
                        Task { await model.load(region: region) }
                    }
                } header: {
                    Text("Couldn't load services")
                } footer: {
                    Text("Check your connection and try again.")
                }
            case let .loaded(catalog):
                Section {
                    StreamingServiceRows(
                        services: catalog.services,
                        query: query,
                        selectedProviderIDs: Set(selectionInRegion.map(\.providerID)),
                        imagePipeline: imagePipeline,
                        toggle: toggle
                    )
                } header: {
                    Text("Available in \(catalog.region.localizedName)")
                } footer: {
                    Text("The list updates by itself. Services you already chose stay here.")
                }
        }
    }

    /// After a country change, only the services that also exist there.
    private var selectionInRegion: [StreamingService] {
        guard case let .loaded(catalog) = model.state, catalog.region == region else { return [] }
        let selected = Set(selectedServices.map(\.providerID))
        return catalog.services.filter { selected.contains($0.providerID) }
    }

    private func toggle(_ service: StreamingService) {
        if let index = selectedServices.firstIndex(where: { $0.providerID == service.providerID }) {
            selectedServices.remove(at: index)
        } else {
            selectedServices.append(service)
        }
    }
}
