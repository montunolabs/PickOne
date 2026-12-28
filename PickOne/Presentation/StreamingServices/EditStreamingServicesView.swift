import SwiftUI

@MainActor
struct EditStreamingServicesView: View {
    @Environment(\.dismiss) private var dismiss
    let profileModel: ViewerProfileViewModel
    let model: StreamingServicesViewModel
    let imagePipeline: ImagePipeline
    @State private var selectedServices: [StreamingService]
    @State private var query = ""

    init(
        profileModel: ViewerProfileViewModel,
        model: StreamingServicesViewModel,
        imagePipeline: ImagePipeline
    ) {
        self.profileModel = profileModel
        self.model = model
        self.imagePipeline = imagePipeline
        _selectedServices = State(initialValue: profileModel.activeProfile?.selectedServices ?? [])
    }

    var body: some View {
        StreamingServicesContent(model: model) { catalog in
            List {
                Section {
                    StreamingServiceRows(
                        services: catalog.services,
                        query: query,
                        selectedProviderIDs: Set(selectedServices.map(\.providerID)),
                        imagePipeline: imagePipeline,
                        toggle: toggle
                    )
                } header: {
                    Text("Available in \(catalog.region.localizedName)")
                } footer: {
                    Text("The list updates by itself. Services you already chose stay here.")
                }
            }
            .searchable(
                text: $query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: Text("Find a service")
            )
            .autocorrectionDisabled()
        }
        .navigationTitle("Services")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    Task {
                        if await profileModel.updateServices(selectedServices) {
                            dismiss()
                        }
                    }
                }
                .disabled(selectedServices.isEmpty || profileModel.isSaving)
            }
        }
    }

    private func toggle(_ service: StreamingService) {
        if let index = selectedServices.firstIndex(where: { $0.providerID == service.providerID }) {
            selectedServices.remove(at: index)
        } else {
            selectedServices.append(service)
        }
    }
}
