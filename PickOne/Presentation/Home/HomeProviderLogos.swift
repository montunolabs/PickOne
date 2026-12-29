import SwiftUI

/// The services that include the movie, in the space the card's actions leave.
@MainActor
struct HomeProviderLogos: View {
    private static let size: CGFloat = 30

    let providers: [HomeDecisionProviderItem]
    let imagePipeline: ImagePipeline

    @State private var logos: [Int: UIImage] = [:]
    @State private var failedLogos: Set<Int> = []

    var body: some View {
        ViewThatFits(in: .horizontal) {
            if providers.count > 1 {
                marks(visibleCount: 2)
            }
            marks(visibleCount: 1)
            if let provider = providers.first {
                mark(provider)
            }
            Color.clear.frame(width: 0, height: Self.size)
        }
        .accessibilityHidden(true)
        .task(id: providers) { await loadLogos() }
    }

    private func marks(visibleCount: Int) -> some View {
        HStack(spacing: 6) {
            ForEach(providers.prefix(visibleCount)) { mark($0) }
            if providers.count > visibleCount {
                Text(verbatim: "+\(providers.count - visibleCount)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
        }
    }

    /// The name stands in when there is no logo or it cannot be loaded.
    @ViewBuilder
    private func mark(_ provider: HomeDecisionProviderItem) -> some View {
        if let logo = logos[provider.id] {
            Image(uiImage: logo)
                .resizable()
                .scaledToFit()
                .frame(width: Self.size, height: Self.size)
                .clipShape(.rect(cornerRadius: 7))
                .overlay {
                    // Keeps the edge of a white logo on a white card.
                    RoundedRectangle(cornerRadius: 7).strokeBorder(.quaternary)
                }
        } else if provider.logoURL == nil || failedLogos.contains(provider.id) {
            Text(provider.name)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize()
        } else {
            RoundedRectangle(cornerRadius: 7)
                .fill(.quaternary)
                .frame(width: Self.size, height: Self.size)
        }
    }

    private func loadLogos() async {
        for provider in providers.prefix(2) where logos[provider.id] == nil {
            guard let url = provider.logoURL else { continue }
            let logo = try? await imagePipeline.loadImage(from: url)
            guard !Task.isCancelled else { return }
            if let logo {
                logos[provider.id] = logo
            } else {
                failedLogos.insert(provider.id)
            }
        }
    }
}
