import SwiftUI

/// Backdrop, poster and title. The backdrop fades into the page so the title
/// stays readable over any image.
@MainActor
struct MovieDetailHeader: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private static let backdropHeight: CGFloat = 330
    let data: MovieDetailPresentationModel
    let imagePipeline: ImagePipeline

    var body: some View {
        layout {
            RemoteImageView(
                url: data.posterURL,
                loader: imagePipeline,
                contentMode: .fill,
                accessibilityLabel: data.title
            )
            .frame(width: 116, height: 174)
            .clipShape(.rect(cornerRadius: 18))
            .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: data.title)
                    .font(.system(.title, design: .serif, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                if let facts = MovieDisplayText.facts(data.releaseYear, data.runtimeText) {
                    Text(verbatim: facts)
                }
                if let rating = data.rating {
                    Text("Average rating: \(rating)")
                }
            }
            .font(.subheadline)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, 200)
        .padding(.horizontal, ScreenStyle.margin)
        .background(alignment: .top) { backdrop }
    }

    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
            : AnyLayout(HStackLayout(alignment: .bottom, spacing: 16))
    }

    private var backdrop: some View {
        Color(.tertiarySystemFill)
            .frame(height: Self.backdropHeight)
            .overlay {
                RemoteImageView(
                    url: data.backdropURL,
                    loader: imagePipeline,
                    contentMode: .fill,
                    accessibilityLabel: data.title
                )
            }
            .clipped()
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.25),
                        .init(color: Color(.systemGroupedBackground).opacity(0.9), location: 0.62),
                        .init(color: Color(.systemGroupedBackground), location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .accessibilityHidden(true)
    }
}
