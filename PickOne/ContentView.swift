import SwiftUI

@MainActor
struct ContentView: View {
    let container: AppContainer

    var body: some View {
        DiscoveryView(
            model: container.discoveryViewModel, marksModel: container.movieMarksModel,
            getMovieDetail: container.getMovieDetail,
            getViewerMovieState: container.getViewerMovieState,
            updateViewerMovieState: container.updateViewerMovieState,
            checkAvailability: container.checkMovieAvailability,
            preparePlaybackOptions: container.preparePlaybackOptions,
            imagePipeline: container.imagePipeline
        )
    }
}
