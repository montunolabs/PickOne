import SwiftUI

/// Entry point for navigating to Movie Detail from any screen.
///
/// It keeps one view model for as long as the destination is on the navigation
/// stack, so an update to the presenting screen cannot replace a loaded detail
/// with a new, unloaded one. Content follows the interface language.
@MainActor
struct MovieDetailDestination: View {
    @Environment(\.locale) private var locale

    let movieID: Int
    let imagePipeline: ImagePipeline
    let navigationDependencies: MovieDetailNavigationDependencies

    var body: some View {
        MovieDetailContent(
            movieID: movieID,
            contentLocale: MovieContentLocale(effectiveLocale: locale),
            imagePipeline: imagePipeline,
            navigationDependencies: navigationDependencies
        )
    }
}

@MainActor
private struct MovieDetailContent: View {
    @State private var model: MovieDetailViewModel
    let contentLocale: MovieContentLocale
    let imagePipeline: ImagePipeline
    let navigationDependencies: MovieDetailNavigationDependencies

    init(
        movieID: Int,
        contentLocale: MovieContentLocale,
        imagePipeline: ImagePipeline,
        navigationDependencies: MovieDetailNavigationDependencies
    ) {
        _model = State(initialValue: navigationDependencies.makeViewModel(
            movieID: movieID,
            contentLocale: contentLocale
        ))
        self.contentLocale = contentLocale
        self.imagePipeline = imagePipeline
        self.navigationDependencies = navigationDependencies
    }

    var body: some View {
        MovieDetailView(
            model: model,
            imagePipeline: imagePipeline,
            navigationDependencies: navigationDependencies
        )
        .onChange(of: contentLocale) {
            Task {
                await model.changeContentLocale(contentLocale)
            }
        }
    }
}
