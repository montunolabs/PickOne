import SwiftUI

enum HomeDecisionLayout {
    static let rowCount: CGFloat = 3
    static let rowSpacing: CGFloat = 12
    static let verticalPadding: CGFloat = 8
    static let maximumRowHeight: CGFloat = 240
    static let posterAspectRatio: CGFloat = 0.63
    private static let minimumColumnWidth: CGFloat = 220
    private static let minimumColumnPosterHeight: CGFloat = 220

    /// Every row has the same height, whatever its movie, artwork, or state.
    /// Three rows fill the screen; a screen or text size that cannot fit them
    /// keeps the readable minimum and scrolls.
    static func rowHeight(availableHeight: CGFloat, minimum: CGFloat) -> CGFloat {
        let gaps = rowSpacing * (rowCount - 1) + verticalPadding * 2
        let fitting = ((availableHeight - gaps) / rowCount).rounded(.down)
        return max(minimum, min(fitting, maximumRowHeight))
    }

    /// A screen too short for three rows but wide enough for three columns
    /// shows the movies side by side, so none is cut off.
    static func showsColumns(availableSize: CGSize, minimumRowHeight: CGFloat) -> Bool {
        let gaps = rowSpacing * (rowCount - 1) + verticalPadding * 2
        let rowsFit = minimumRowHeight * rowCount + gaps <= availableSize.height
        return !rowsFit
            && columnWidth(availableWidth: availableSize.width) >= minimumColumnWidth
            && availableSize.height >= minimumRowHeight + minimumColumnPosterHeight + verticalPadding * 2
    }

    static func columnWidth(availableWidth: CGFloat) -> CGFloat {
        ((availableWidth - rowSpacing * (rowCount - 1)) / rowCount).rounded(.down)
    }

    /// Fills the height, up to the one that shows the whole poster.
    static func columnHeight(
        availableHeight: CGFloat,
        columnWidth: CGFloat,
        detailsHeight: CGFloat
    ) -> CGFloat {
        min(availableHeight - verticalPadding * 2, columnWidth * 1.5 + detailsHeight)
    }
}

enum HomeDecisionTransition {
    static func animation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.2)
    }
}

@MainActor
enum HomeDecisionArtworkLoader {
    static func load(
        posterURL: URL?,
        backdropURL: URL?,
        using loader: any ImageLoading
    ) async -> UIImage? {
        if let posterURL, let image = try? await loader.loadImage(from: posterURL) {
            return image
        }
        guard !Task.isCancelled else { return nil }
        if let backdropURL, let image = try? await loader.loadImage(from: backdropURL) {
            return image
        }
        return nil
    }
}

/// A capsule or circle that stays quiet until its action is the one to take.
struct HomeCardButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    var isProminent = false
    var isIcon = false

    func makeBody(configuration: Configuration) -> some View {
        ZStack {
            // Icons take the height of a line of text, so swapping one for the
            // other never resizes the card.
            Text(verbatim: " ").accessibilityHidden(true)
            configuration.label
        }
        .font(.subheadline.weight(.semibold))
        .padding(.horizontal, isIcon ? 0 : 14)
        .frame(minWidth: 44, minHeight: 44)
        .foregroundStyle(isProminent ? AnyShapeStyle(.white) : AnyShapeStyle(.tint))
        .background(
            isProminent ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.tertiarySystemFill)),
            in: .capsule
        )
        .contentShape(.capsule)
        .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.4)
    }
}
