import SwiftUI

@MainActor
struct SettingsView: View {
    @Bindable var model: ViewerProfileViewModel
    let releaseWindowModel: ReleaseWindowViewModel
    let pilotInsightsModel: PilotInsightsViewModel
    let myMoviesModel: MyMoviesViewModel
    let imagePipeline: ImagePipeline
    let movieDetailDependencies: MovieDetailNavigationDependencies
    @Binding var navigationPath: [SettingsRoute]
    @State private var confirmsResetProfile = false

    var body: some View {
        NavigationStack(path: $navigationPath) {
            List {
                Section("Preferences") {
                    NavigationLink("My movies", value: SettingsRoute.myMovies)

                    NavigationLink(
                        "Streaming services",
                        value: SettingsRoute.streamingServices
                    )

                    Button(
                        model.recalibrationDraft == nil
                            ? "Repeat calibration"
                            : "Continue calibration"
                    ) {
                        Task { await model.startRecalibration() }
                    }

                    Button("Reset preferences", role: .destructive) {
                        confirmsResetProfile = true
                    }
                }

                Section {
                    Picker(
                        "Release date",
                        selection: Binding(
                            get: { releaseWindowModel.selection },
                            set: { releaseWindowModel.select($0) }
                        )
                    ) {
                        ForEach(ReleaseWindow.allCases, id: \.self) { window in
                            Text(window.title).tag(window)
                        }
                    }
                    .accessibilityIdentifier("release-window-picker")
                } footer: {
                    Text("Home only recommends movies released in this period, plus the ones on your Watchlist.")
                }

                Section {
                    // Local pilot measurement is a development tool, not a
                    // feature of the published app.
                    #if DEBUG
                        NavigationLink("Pilot insights") {
                            PilotInsightsView(model: pilotInsightsModel)
                        }
                        .accessibilityIdentifier("pilot-insights-link")
                    #endif
                    NavigationLink("About") {
                        AboutView(showsDoneButton: false)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationDestination(for: SettingsRoute.self) { route in
                switch route {
                    case .myMovies:
                        MyMoviesView(
                            model: myMoviesModel,
                            imagePipeline: imagePipeline,
                            movieDetailDependencies: myMoviesDetailDependencies
                        )
                    case .streamingServices:
                        EditStreamingServicesView(model: model)
                }
            }
            .confirmationDialog(
                ViewerProfileCopy.resetTitle,
                isPresented: $confirmsResetProfile,
                titleVisibility: .visible
            ) {
                Button("Reset preferences", role: .destructive) {
                    Task { await model.resetProfile() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(ViewerProfileCopy.resetBody)
            }
        }
    }

    private var myMoviesDetailDependencies: MovieDetailNavigationDependencies {
        movieDetailDependencies.refreshingProjection {
            await myMoviesModel.load()
        }
    }
}

private extension ReleaseWindow {
    var title: LocalizedStringKey {
        switch self {
            case .lastTwoYears: "Last 2 years"
            case .lastFiveYears: "Last 5 years"
            case .lastTenYears: "Last 10 years"
            case .anyTime: "Any date"
        }
    }
}

enum SettingsRoute: Hashable {
    case myMovies
    case streamingServices
}

@MainActor
private struct EditStreamingServicesView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var model: ViewerProfileViewModel
    @State private var selectedProviderIDs: Set<Int>

    init(model: ViewerProfileViewModel) {
        self.model = model
        _selectedProviderIDs = State(
            initialValue: Set(model.activeProfile?.selectedServices.map(\.providerID) ?? [])
        )
    }

    var body: some View {
        List {
            Section {
                Text(ViewerProfileCopy.region)
                    .foregroundStyle(.secondary)
            }

            Section("Streaming services") {
                ForEach(PilotStreamingService.allowlist, id: \.providerID) { service in
                    Button {
                        toggle(service)
                    } label: {
                        HStack {
                            Text(service.preferencesName)
                                .foregroundStyle(.primary)
                            Spacer()
                            if selectedProviderIDs.contains(service.providerID) {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Streaming services")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    Task {
                        let services = PilotStreamingService.allowlist.filter {
                            selectedProviderIDs.contains($0.providerID)
                        }
                        if await model.updateServices(services) {
                            dismiss()
                        }
                    }
                }
                .disabled(selectedProviderIDs.isEmpty || model.isSaving)
            }
        }
    }

    private func toggle(_ service: PilotStreamingService) {
        if selectedProviderIDs.contains(service.providerID) {
            selectedProviderIDs.remove(service.providerID)
        } else {
            selectedProviderIDs.insert(service.providerID)
        }
    }
}
