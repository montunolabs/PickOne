import SwiftUI

@MainActor
struct MyMoviesView: View {
    @Bindable var model: MyMoviesViewModel
    let imagePipeline: ImagePipeline
    let movieDetailDependencies: MovieDetailNavigationDependencies

    var body: some View {
        content
            .background(Color(.systemGroupedBackground))
            .navigationTitle("My movies")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await model.load()
                await model.confirmationModel?.refresh()
            }
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
            case .loading:
                MovieCardPlaceholders(label: "Loading your movies...")
            case .empty:
                VStack(spacing: 0) {
                    pendingConfirmations.padding(ScreenStyle.margin)
                    EmptyStateView(
                        title: String(localized: "No movies yet"),
                        message: String(
                            localized: "Your rated, watched, and not interested movies will appear here."
                        ),
                        systemImage: "film.stack",
                        actionTitle: nil,
                        action: nil
                    )
                }
            case .loaded:
                ScrollView {
                    VStack(spacing: ScreenStyle.cardSpacing) {
                        pendingConfirmations
                        rows
                    }
                    .padding(.horizontal, ScreenStyle.margin)
                    .padding(.vertical, 8)
                }
                // Another group starts from its first movie.
                .id(model.filter)
                .safeAreaBar(edge: .top) { filters }
            case let .failure(message):
                EmptyStateView(
                    title: String(localized: "Couldn't load your movies"),
                    message: message,
                    systemImage: "exclamationmark.triangle",
                    actionTitle: "Retry",
                    action: { Task { await model.load() } }
                )
        }
    }

    @ViewBuilder
    private var pendingConfirmations: some View {
        if let confirmation = model.confirmationModel {
            PendingConfirmationsView(model: confirmation)
        }
    }

    private var filters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(MyMoviesFilter.allCases, id: \.self) { filter in
                    let isSelected = model.filter == filter
                    Button {
                        model.filter = filter
                    } label: {
                        Text(filter.title)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .foregroundStyle(isSelected ? Color.white : Color.primary)
                            .background(
                                isSelected
                                    ? AnyShapeStyle(.tint)
                                    : AnyShapeStyle(Color(.secondarySystemFill)),
                                in: .capsule
                            )
                            .contentShape(.capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier("my-movies-filter-\(filter)")
                }
            }
            .padding(.horizontal, ScreenStyle.margin)
            .padding(.vertical, 8)
        }
        .scrollIndicators(.hidden)
    }

    @ViewBuilder
    private var rows: some View {
        let items = model.visibleItems
        if items.isEmpty {
            Text("No movies in this group yet.")
                .foregroundStyle(.secondary)
                .padding(.vertical, 40)
        }
        LazyVStack(spacing: ScreenStyle.cardSpacing) {
            ForEach(items) { item in
                NavigationLink {
                    MovieDetailDestination(
                        movieID: item.id,
                        imagePipeline: imagePipeline,
                        navigationDependencies: movieDetailDependencies
                    )
                } label: {
                    MovieCardRow(
                        title: item.title,
                        detail: item.releaseYear,
                        posterURL: model.posterURL(for: item),
                        status: item.status,
                        imagePipeline: imagePipeline
                    ) {
                        if item.hasPickOneProvenance {
                            Text("Chosen with Three for Tonight")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .accessibilityIdentifier("pickone-provenance-\(item.id)")
                        }
                    }
                }
                .buttonStyle(.plain)
                .task { await model.loadPosterIfMissing(for: item) }
                .accessibilityIdentifier("my-movies-row-\(item.id)")
            }
        }
    }
}
