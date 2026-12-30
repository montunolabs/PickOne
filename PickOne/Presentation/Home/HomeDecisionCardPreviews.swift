#if DEBUG
    import SwiftUI

    @MainActor
    private enum HomeDecisionCardPreviews {
        static func card(
            isSafeChoice: Bool,
            providerCount: Int,
            title: String = "La llegada",
            fallback: Bool = false
        ) -> some View {
            Group {
                if let item = item(
                    isSafeChoice: isSafeChoice,
                    providerCount: providerCount,
                    title: title,
                    fallback: fallback
                ) {
                    ScrollView {
                        HomeDecisionCard(
                            item: item,
                            pickModel: HomePickViewModel(
                                manage: ManageViewingDecision(repository: PreviewPickRepository())
                            ),
                            imagePipeline: imagePipeline(),
                            updateViewerMovieState: PreviewFeedbackUpdate(),
                            viewerStateDidChange: { _ in }
                        )
                        .padding(24)
                    }
                    .background(Color(.systemBackground))
                }
            }
        }

        private static func item(
            isSafeChoice: Bool,
            providerCount: Int,
            title: String,
            fallback: Bool
        ) -> HomeDecisionMovieItem? {
            guard let metadata = try? MovieFeedbackMetadata(
                title: title, releaseYear: 2016, posterPath: nil
            ) else { return nil }
            let services = Array(StreamingService.pilotServices.prefix(providerCount))
            return HomeDecisionMovieItem(
                id: isSafeChoice ? 101 : 202,
                title: title,
                hasCurrentLocaleTitle: true,
                posterURL: nil,
                backdropURL: fallback ? nil : URL(string: "https://preview.invalid/home-backdrop.png"),
                decisionRole: isSafeChoice ? .safeChoice : .stretchChoice,
                role: isSafeChoice ? "01 · LA APUESTA SEGURA" : "02 · CAMBIA DE REGISTRO",
                reason: "Ciencia ficción y drama, como Interstellar, que te encantó.",
                details: "2016 · 116 min · Ciencia ficción",
                providers: services.map { service in
                    HomeDecisionProviderItem(
                        id: service.providerID,
                        name: service.name
                    )
                },
                region: .spain,
                isSaved: false,
                feedbackMetadata: metadata
            )
        }

        private static func imagePipeline() -> ImagePipeline {
            let cache = ImageCache()
            let renderer = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 400))
            let artwork = renderer.image { context in
                UIColor.systemIndigo.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 600, height: 400))
                UIColor.systemTeal.setFill()
                context.fill(CGRect(x: 280, y: 0, width: 320, height: 400))
            }
            if let url = URL(string: "https://preview.invalid/home-backdrop.png") {
                cache.insert(artwork, for: url)
            }
            return ImagePipeline(cache: cache)
        }
    }

    private enum PreviewUnavailable: Error { case offline }

    private struct PreviewPickRepository: ViewingDecisionRepository {
        func snapshot() async throws -> ViewingDecisionState {
            throw PreviewUnavailable.offline
        }

        func apply(_: ViewingDecisionOperation) async throws -> ViewingDecisionReceipt {
            throw PreviewUnavailable.offline
        }
    }

    private struct PreviewFeedbackUpdate: UpdateViewerMovieStateUseCase {
        func execute(
            transition _: ViewerMovieStateTransition,
            metadata _: MovieFeedbackMetadata
        ) async throws -> ViewerMovieStateChange {
            throw PreviewUnavailable.offline
        }
    }

    #Preview("Safe · one service") {
        HomeDecisionCardPreviews.card(isSafeChoice: true, providerCount: 1)
    }

    #Preview("Alternative · two services") {
        HomeDecisionCardPreviews.card(isSafeChoice: false, providerCount: 2)
    }

    #Preview("Safe · four services") {
        HomeDecisionCardPreviews.card(isSafeChoice: true, providerCount: 4)
    }

    #Preview("Safe · long title · XXXL") {
        HomeDecisionCardPreviews.card(
            isSafeChoice: true,
            providerCount: 4,
            title: "Una película extraordinariamente larga que debe leerse por completo"
        )
        .environment(\.dynamicTypeSize, .accessibility5)
    }

    #Preview("Safe · no artwork") {
        HomeDecisionCardPreviews.card(isSafeChoice: true, providerCount: 4, fallback: true)
    }
#endif
