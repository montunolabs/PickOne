import SwiftUI

extension MovieReaction {
    var title: String {
        switch self {
            case .loveIt: String(localized: "Loved it")
            case .likeIt: String(localized: "Liked it")
            case .itWasOkay: String(localized: "It was okay")
            case .didNotLikeIt: String(localized: "Didn't like it")
        }
    }

    var symbolName: String {
        switch self {
            case .loveIt: "heart"
            case .likeIt: "hand.thumbsup"
            case .itWasOkay: "face.smiling"
            case .didNotLikeIt: "hand.thumbsdown"
        }
    }
}

/// An icon over a short label. Larger text gets wider tiles, then full rows.
@MainActor
struct FeedbackTile: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isEnabled) private var isEnabled
    @ScaledMetric(relativeTo: .title3) private var iconHeight = 26.0
    let title: String
    let systemImage: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            layout {
                Image(systemName: systemImage)
                    .symbolVariant(isSelected ? .fill : .none)
                    .font(.title3)
                    // Symbols differ in height and would misalign the row.
                    .frame(height: iconHeight)
                    // In dark mode the system fills the outline face, which
                    // would look selected.
                    .environment(\.colorScheme, .light)
                    .accessibilityHidden(true)
                Text(verbatim: title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 60)
            .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.tint))
            .background(
                isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.tertiarySystemFill)),
                in: .rect(cornerRadius: 18)
            )
            .contentShape(.rect(cornerRadius: 18))
            .opacity(isEnabled ? 1 : 0.4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(HStackLayout(spacing: 12))
            : AnyLayout(VStackLayout(spacing: 6))
    }
}

/// Puts feedback tiles side by side while their labels fit.
@MainActor
struct FeedbackTileGrid<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let columns: Int
    @ViewBuilder let content: Content

    var body: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: count),
            spacing: 8
        ) { content }
    }

    private var count: Int {
        if dynamicTypeSize.isAccessibilitySize { return 1 }
        return dynamicTypeSize >= .xxLarge ? min(columns, 2) : columns
    }
}

@MainActor
struct MovieReactionPicker: View {
    let selected: MovieReaction?
    let identifierPrefix: String
    let select: (MovieReaction) -> Void

    var body: some View {
        FeedbackTileGrid(columns: MovieReaction.allCases.count) {
            ForEach(MovieReaction.allCases, id: \.rawValue) { reaction in
                FeedbackTile(
                    title: reaction.title,
                    systemImage: reaction.symbolName,
                    isSelected: reaction == selected,
                    action: { select(reaction) }
                )
                .accessibilityIdentifier("\(identifierPrefix)-\(reaction.rawValue)")
            }
        }
    }
}
