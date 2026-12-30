import SwiftUI

/// Backdrop and title. The backdrop fades into the page so the title stays
/// readable over any image.
@MainActor
struct MovieDetailHeader: View {
    private static let backdropHeight: CGFloat = 340
    private static let titleTop: CGFloat = 252
    let data: MovieDetailPresentationModel
    let imagePipeline: ImagePipeline

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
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
        .padding(.top, Self.titleTop)
        .padding(.horizontal, ScreenStyle.margin)
        .background(alignment: .top) { backdrop }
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
            .accessibilityHidden(true)
    }
}
