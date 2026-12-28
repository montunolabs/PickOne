import Foundation
@testable import PickOne
import SwiftUI
import Testing

@MainActor
struct HomeDecisionVisualTests {
    @Test("three equal rows fill the screen between a readable minimum and a maximum")
    func rowHeight() {
        #expect(HomeDecisionLayout.rowHeight(availableHeight: 670, minimum: 196) == 210)
        #expect(HomeDecisionLayout.rowHeight(availableHeight: 500, minimum: 196) == 196)
        #expect(HomeDecisionLayout.rowHeight(availableHeight: 1200, minimum: 196) == 240)
        #expect(HomeDecisionLayout.rowHeight(availableHeight: 670, minimum: 260) == 260)
    }

    @Test("Reduce Motion removes nonessential set transitions without removing content")
    func reducedMotionTransition() {
        #expect(HomeDecisionTransition.animation(reduceMotion: true) == nil)
        #expect(HomeDecisionTransition.animation(reduceMotion: false) != nil)
    }

    @Test("artwork prefers the poster and falls through actual loading failures")
    func artworkFallback() async {
        let posterURL = URL(string: "https://example.com/poster.jpg")
        let backdropURL = URL(string: "https://example.com/backdrop.jpg")
        let expectations: [(failing: Set<String>, width: CGFloat?)] = [
            ([], 2), (["/poster.jpg"], 3), (["/poster.jpg", "/backdrop.jpg"], nil),
        ]
        for expectation in expectations {
            let artwork = await HomeDecisionArtworkLoader.load(
                posterURL: posterURL, backdropURL: backdropURL,
                using: ArtworkStub(failingPaths: expectation.failing)
            )
            #expect(artwork?.size.width == expectation.width)
        }
    }
}

private struct ArtworkStub: ImageLoading {
    let failingPaths: Set<String>

    func loadImage(from url: URL) async throws -> UIImage {
        if failingPaths.contains(url.path) { throw ArtworkFailure.unavailable }
        let width = url.path == "/poster.jpg" ? 2 : 3
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: 1)).image { _ in }
    }
}

private enum ArtworkFailure: Error {
    case unavailable
}
