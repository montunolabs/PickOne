import SwiftUI

enum ScreenStyle {
    static let margin: CGFloat = 20
    static let cardRadius: CGFloat = 24
    static let cardSpacing: CGFloat = 12
}

extension View {
    /// The large serif title used by every main screen. The navigation title
    /// stays set, so back buttons and VoiceOver still name the screen.
    func screenTitle(_ title: LocalizedStringKey) -> some View {
        navigationTitle(title)
            .toolbarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text(title)
                        .font(.system(.title, design: .serif, weight: .semibold))
                        .fixedSize()
                        .accessibilityAddTraits(.isHeader)
                }
                .sharedBackgroundVisibility(.hidden)
            }
            .background(Color(.systemGroupedBackground))
    }

    func cardBackground() -> some View {
        background(
            Color(.secondarySystemGroupedBackground),
            in: .rect(cornerRadius: ScreenStyle.cardRadius)
        )
    }

    /// The one filled button of a screen.
    func primaryAction() -> some View {
        buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
    }
}

/// A title and its content on a card.
@MainActor
struct CardSection<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardBackground()
    }
}

/// A sheet as tall as its content. Content taller than the screen scrolls.
@MainActor
struct FittedSheet<Content: View>: View {
    @State private var height: CGFloat = 360
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            content
                .padding(ScreenStyle.margin)
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.height(height)])
        .presentationBackground(Color(.systemGroupedBackground))
    }
}

/// The movie a sheet is about, with a way to close it.
@MainActor
struct MovieSheetHeader: View {
    let title: String
    let detail: String?
    let posterURL: URL?
    let imagePipeline: ImagePipeline
    let close: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RemoteImageView(
                url: posterURL,
                loader: imagePipeline,
                contentMode: .fill,
                accessibilityLabel: title
            )
            .frame(width: 56, height: 84)
            .clipShape(.rect(cornerRadius: 12))
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.title3, design: .serif, weight: .semibold))
                if let detail {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: close) {
                Image(systemName: "xmark")
            }
            .buttonStyle(HomeCardButtonStyle(isIcon: true))
            .accessibilityLabel(Text("Close"))
        }
    }
}
