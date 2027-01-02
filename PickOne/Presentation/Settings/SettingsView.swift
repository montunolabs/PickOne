import SwiftUI

@MainActor
struct SettingsView: View {
    @Bindable var model: ViewerProfileViewModel
    let streamingServicesModel: StreamingServicesViewModel
    let storeCountryModel: StoreCountryModel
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
                Section("Recommendations") {
                    NavigationLink(value: SettingsRoute.streamingServices) {
                        SettingsRow(
                            title: "Country and services",
                            systemImage: "tv",
                            detail: selectedServices
                        )
                    }
                    if let region = model.activeProfile?.region,
                       let storeRegion = storeCountryModel.regionToOffer(insteadOf: region)
                    {
                        StoreCountryNotice(region: region, storeRegion: storeRegion)
                    }
                    Button {
                        Task { await model.startRecalibration() }
                    } label: {
                        SettingsRow(
                            title: model.recalibrationDraft == nil
                                ? "Repeat calibration"
                                : "Continue calibration",
                            systemImage: "star"
                        )
                    }
                    .foregroundStyle(Color.primary)
                }

                Section {
                    releaseWindow
                } footer: {
                    Text("Home only recommends movies released in this period, plus the ones on your Watchlist.")
                }

                Section("Your activity") {
                    NavigationLink(value: SettingsRoute.myMovies) {
                        SettingsRow(
                            title: "My movies",
                            systemImage: "film.stack",
                            detail: String(localized: "Rated, watched and dismissed")
                        )
                    }
                }

                Section {
                    NavigationLink {
                        AboutView(showsDoneButton: false)
                    } label: {
                        SettingsRow(title: "About", systemImage: "info.circle")
                    }
                    // Local pilot measurement is a development tool, not a
                    // feature of the published app.
                    #if DEBUG
                        NavigationLink {
                            PilotInsightsView(model: pilotInsightsModel)
                        } label: {
                            SettingsRow(title: "Pilot insights", systemImage: "chart.bar")
                        }
                        .accessibilityIdentifier("pilot-insights-link")
                    #endif
                } header: {
                    Text(verbatim: AppConfiguration.displayName)
                }

                Section {
                    Button(role: .destructive) {
                        confirmsResetProfile = true
                    } label: {
                        SettingsRow(title: "Reset preferences", systemImage: "trash")
                    }
                    .tint(.red)
                    // On the button, because the dialog points at the view that presents it.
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
            .screenTitle("Settings")
            .task { await storeCountryModel.load() }
            .navigationDestination(for: SettingsRoute.self) { route in
                switch route {
                    case .myMovies:
                        MyMoviesView(
                            model: myMoviesModel,
                            imagePipeline: imagePipeline,
                            movieDetailDependencies: myMoviesDetailDependencies
                        )
                    case .streamingServices:
                        streamingServices()
                    case let .changeCountry(region):
                        streamingServices(proposedRegion: region)
                }
            }
        }
    }

    private func streamingServices(proposedRegion: ViewingRegion? = nil) -> some View {
        EditStreamingServicesView(
            profileModel: model,
            model: streamingServicesModel,
            imagePipeline: imagePipeline,
            proposedRegion: proposedRegion
        )
    }

    private var selectedServices: String {
        guard let profile = model.activeProfile else { return "" }
        return ([profile.region.localizedName] + profile.selectedServices.map(\.displayName))
            .joined(separator: ", ")
    }

    private var releaseWindow: some View {
        Picker(
            selection: Binding(
                get: { releaseWindowModel.selection },
                set: { releaseWindowModel.select($0) }
            )
        ) {
            ForEach(ReleaseWindow.allCases, id: \.self) { window in
                Text(window.title).tag(window)
            }
        } label: {
            SettingsRow(title: "Release date", systemImage: "calendar")
        }
        .accessibilityIdentifier("release-window-picker")
    }

    private var myMoviesDetailDependencies: MovieDetailNavigationDependencies {
        movieDetailDependencies.refreshingProjection {
            await myMoviesModel.load()
        }
    }
}

/// Tells the viewer that the movies come from another country than the one of
/// their App Store account. The services are chosen again there, so the button
/// opens that screen instead of changing the country at once.
@MainActor
private struct StoreCountryNotice: View {
    let region: ViewingRegion
    let storeRegion: ViewingRegion

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Image(systemName: "exclamationmark.circle")
                .foregroundStyle(.secondary)
                .frame(minWidth: 26)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 10) {
                Text(
                    """
                    You're seeing the catalog for \(region.localizedName), but your App Store account is from \
                    \(storeRegion.localizedName).
                    """
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
                NavigationLink(value: SettingsRoute.changeCountry(storeRegion)) {
                    Text("Change to \(storeRegion.localizedName)")
                        .foregroundStyle(.tint)
                }
                .accessibilityIdentifier("change-to-store-country")
            }
        }
    }
}

@MainActor
private struct SettingsRow: View {
    let title: LocalizedStringKey
    let systemImage: String
    var detail: String?

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .foregroundStyle(.tint)
                .frame(minWidth: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let detail, !detail.isEmpty {
                    Text(verbatim: detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: detail ?? ""))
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
    case changeCountry(ViewingRegion)
}
