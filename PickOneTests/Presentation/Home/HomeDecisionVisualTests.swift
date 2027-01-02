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

    @Test(
        "columns replace rows only where three rows do not fit and three columns do",
        arguments: [
            (CGSize(width: 776, height: 571), true), // iPhone Duo, open
            (CGSize(width: 620, height: 800), false), // iPhone Duo, open and upright
            (CGSize(width: 331, height: 580), false), // iPhone Duo, closed
            (CGSize(width: 508, height: 372), false), // iPhone Duo, closed on its side
            (CGSize(width: 710, height: 330), false), // iPhone on its side
            (CGSize(width: 362, height: 640), false), // iPhone upright
        ]
    )
    func columns(size: CGSize, expected: Bool) {
        #expect(HomeDecisionLayout.showsColumns(
            availableSize: size, minimumRowHeight: 208
        ) == expected)
    }

    @Test("columns share the width, fill the height, and never stretch the poster")
    func columnSize() {
        #expect(HomeDecisionLayout.columnWidth(availableWidth: 776) == 250)
        #expect(HomeDecisionLayout.columnHeight(
            availableHeight: 571, columnWidth: 250, detailsHeight: 208
        ) == 555)
        #expect(HomeDecisionLayout.columnHeight(
            availableHeight: 900, columnWidth: 250, detailsHeight: 208
        ) == 583)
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
