import SwiftUI

/// Backdrop and title. The backdrop fades into the page so the title stays
/// readable over any image.
@MainActor
struct MovieDetailHeader: View {
    private static let backdropHeight: CGFloat = 340
    private static let titleTop: CGFloat = 252
    let data: MovieDetailPresentationModel
    let imagePipeline: ImagePipeline
    let isPlayingTrailer: Bool
    let playTrailer: @MainActor () -> Void

    var body: some View {
        facts.background(alignment: .top) {
            if !isPlayingTrailer { backdrop.transition(.opacity) }
        }
    }

    @ViewBuilder
    private var trailerButton: some View {
        if let trailer = data.trailer, !isPlayingTrailer {
            Button(action: playTrailer) {
                Label(
                    trailer.languageCode == TrailerPlayer
                        .appLanguageCode ? "Watch trailer" : "Watch trailer (in English)",
                    systemImage: "play.fill"
                )
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 4)
                .frame(minHeight: 32)
            }
            .buttonStyle(.glass)
            .accessibilityIdentifier("watch-trailer")
        }
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: 4) {
            trailerButton.padding(.bottom, 8)
            Text(verbatim: data.title)
                .font(.system(.title, design: .serif, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            if let facts = MovieDisplayText.facts(data.releaseYear, data.runtimeText) {
                Text(verbatim: facts)
            }
            if let genres = data.genresText {
                Text(verbatim: genres)
            }
            if let rating = data.rating {
                Text("Average rating: \(rating)")
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, isPlayingTrailer ? 16 : Self.titleTop - (data.trailer == nil ? 0 : 56))
        .padding(.horizontal, ScreenStyle.margin)
    }

    private var backdrop: some View {
        Color(.tertiarySystemFill)
            .frame(height: Self.backdropHeight)
            .overlay {
                // Some movies only have a poster.
                RemoteImageView(
                    url: data.backdropURL ?? data.posterURL,
                    loader: imagePipeline,
                    contentMode: .fill,
                    accessibilityLabel: data.title
                )
            }
            .clipped()
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.4),
                        .init(color: Color(.systemGroupedBackground).opacity(0.9), location: 0.74),
                        .init(color: Color(.systemGroupedBackground), location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            // The image also fills the space beside the clock and the camera.
            .ignoresSafeArea(edges: .horizontal)
            .accessibilityHidden(true)
    }
}
