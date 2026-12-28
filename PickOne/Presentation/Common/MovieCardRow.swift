import SwiftUI

/// What the viewer already told PickOne about a movie.
struct MovieCardStatus: Equatable {
    let text: String
    let systemImage: String
    var isMuted = false

    static func reaction(_ reaction: MovieReaction) -> MovieCardStatus {
        MovieCardStatus(text: reaction.title, systemImage: reaction.symbolName)
    }

    /// The most specific fact comes first.
    init?(_ feedback: MovieFeedbackPresentationModel?) {
        guard let feedback else { return nil }
        if let reaction = feedback.reaction {
            self = .reaction(reaction)
        } else if feedback.isWatched {
            self.init(text: String(localized: "Watched"), systemImage: "eye")
        } else if feedback.isNotInterested {
            self.init(text: String(localized: "Not interested"), systemImage: "nosign", isMuted: true)
        } else if feedback.isInWatchlist {
            self.init(text: String(localized: "On your Watchlist"), systemImage: "bookmark")
        } else {
            return nil
        }
    }

    init(text: String, systemImage: String, isMuted: Bool = false) {
        self.text = text
        self.systemImage = systemImage
        self.isMuted = isMuted
    }
}

/// A movie in a list: poster, title, facts, and the viewer's own status.
@MainActor
struct MovieCardRow<Footer: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var scaledPosterWidth = 64.0
    let title: String
    let detail: String?
    let posterURL: URL?
    let status: MovieCardStatus?
    let imagePipeline: ImagePipeline
    @ViewBuilder let footer: Footer

    var body: some View {
        layout {
            RemoteImageView(
                url: posterURL,
                loader: imagePipeline,
                contentMode: .fill,
                accessibilityLabel: title
            )
            .frame(width: posterWidth, height: posterWidth * 1.5)
            .clipShape(.rect(cornerRadius: 14))
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: title)
                    .font(.system(.title3, design: .serif, weight: .semibold))
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                    .multilineTextAlignment(.leading)
                if let detail {
                    Text(verbatim: detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let status {
                    HStack(spacing: 6) {
                        Image(systemName: status.systemImage).accessibilityHidden(true)
                        Text(verbatim: status.text)
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(status.isMuted ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint))
                }
                footer
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .cardBackground()
        .contentShape(.rect(cornerRadius: ScreenStyle.cardRadius))
        .accessibilityElement(children: .combine)
    }

    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 14))
    }

    private var posterWidth: CGFloat {
        min(scaledPosterWidth, 96)
    }
}

extension MovieCardRow where Footer == EmptyView {
    init(
        title: String,
        detail: String?,
        posterURL: URL?,
        status: MovieCardStatus?,
        imagePipeline: ImagePipeline
    ) {
        self.init(
            title: title,
            detail: detail,
            posterURL: posterURL,
            status: status,
            imagePipeline: imagePipeline
        ) { EmptyView() }
    }
}

/// Holds the place of movie rows while they load.
@MainActor
struct MovieCardPlaceholders: View {
    let label: LocalizedStringKey

    var body: some View {
        ScrollView {
            VStack(spacing: ScreenStyle.cardSpacing) {
                ForEach(0 ..< 5, id: \.self) { _ in
                    HStack(spacing: 14) {
                        RoundedRectangle(cornerRadius: 14)
                            .frame(width: 64, height: 96)
                        VStack(alignment: .leading, spacing: 10) {
                            Capsule().frame(width: 180, height: 16)
                            Capsule().frame(width: 110, height: 12)
                        }
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(Color(.tertiarySystemFill))
                    .padding(10)
                    .cardBackground()
                }
            }
            .padding(.horizontal, ScreenStyle.margin)
            .padding(.vertical, 8)
        }
        .scrollDisabled(true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityAddTraits(.updatesFrequently)
    }
}
