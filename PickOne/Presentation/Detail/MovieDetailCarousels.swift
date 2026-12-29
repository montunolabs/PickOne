import SwiftUI

@MainActor
struct CreditsSection: View {
    let directorName: String?
    let cast: [CastItem]
    let isUnavailable: Bool
    let imagePipeline: ImagePipeline

    var body: some View {
        CardSection(title: "Cast & Crew") {
            if isUnavailable || (directorName ?? "").isEmpty && cast.isEmpty {
                Text("Credits are unavailable right now.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                if let directorName, !directorName.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Direction")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Text(verbatim: directorName)
                            .font(.subheadline)
                    }
                    .accessibilityElement(children: .combine)
                }
                if !cast.isEmpty {
                    CardCarousel {
                        ForEach(cast) { CastMemberView(member: $0, imagePipeline: imagePipeline) }
                    }
                }
            }
        }
    }
}

@MainActor
private struct CastMemberView: View {
    @ScaledMetric(relativeTo: .footnote) private var width = 84.0
    let member: CastItem
    let imagePipeline: ImagePipeline

    var body: some View {
        VStack(spacing: 6) {
            photo
                .frame(width: 72, height: 72)
                .clipShape(.circle)
                .accessibilityHidden(true)
            VStack(spacing: 2) {
                Text(verbatim: member.name)
                    .font(.footnote.weight(.semibold))
                if let character = member.character {
                    Text(verbatim: character)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(2)
            .multilineTextAlignment(.center)
        }
        .frame(width: width)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var photo: some View {
        if let url = member.photoURL {
            // Faces sit in the upper part of a portrait, just below its edge.
            Color(.tertiarySystemFill)
                .overlay(alignment: .top) {
                    RemoteImageView(
                        url: url,
                        loader: imagePipeline,
                        contentMode: .fill,
                        accessibilityLabel: member.name
                    )
                    .frame(width: 72, height: 108)
                    .offset(y: -8)
                }
        } else {
            Color(.tertiarySystemFill)
                .overlay {
                    Image(systemName: "person.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
        }
    }
}

@MainActor
struct SimilarMoviesSection: View {
    let movies: [SimilarMovieItem]
    let imagePipeline: ImagePipeline
    let navigationDependencies: MovieDetailNavigationDependencies

    var body: some View {
        CardSection(title: "Similar movies") {
            CardCarousel {
                ForEach(movies) { movie in
                    NavigationLink {
                        MovieDetailDestination(
                            movieID: movie.id,
                            imagePipeline: imagePipeline,
                            navigationDependencies: navigationDependencies
                        )
                    } label: {
                        SimilarMovieView(movie: movie, imagePipeline: imagePipeline)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("similar-movie-\(movie.id)")
                }
            }
        }
    }
}

@MainActor
private struct SimilarMovieView: View {
    @ScaledMetric(relativeTo: .footnote) private var width = 108.0
    let movie: SimilarMovieItem
    let imagePipeline: ImagePipeline

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Color(.tertiarySystemFill)
                .aspectRatio(2 / 3, contentMode: .fit)
                .overlay {
                    RemoteImageView(
                        url: movie.posterURL,
                        loader: imagePipeline,
                        contentMode: .fill,
                        accessibilityLabel: movie.title
                    )
                }
                .clipShape(.rect(cornerRadius: 14))
                .accessibilityHidden(true)
            Text(verbatim: movie.title)
                .font(.footnote.weight(.medium))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .frame(width: width)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// A row that scrolls sideways to the edges of its card.
@MainActor
private struct CardCarousel<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView(.horizontal) {
            // Not lazy, so the row is as tall as its tallest item.
            HStack(alignment: .top, spacing: 12) {
                content
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .padding(.horizontal, -16)
    }
}
