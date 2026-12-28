import SwiftUI

@MainActor
struct SettingsView: View {
    @Bindable var model: ViewerProfileViewModel
    let streamingServicesModel: StreamingServicesViewModel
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
                        EditStreamingServicesView(
                            profileModel: model,
                            model: streamingServicesModel,
                            imagePipeline: imagePipeline
                        )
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
