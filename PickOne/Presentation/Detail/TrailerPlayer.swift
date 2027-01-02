import SwiftUI
import WebKit

/// YouTube's own player. Its rules forbid another player, and anything drawn
/// over this one. Nothing reaches YouTube until this view exists.
struct TrailerPlayer: UIViewRepresentable {
    let trailer: MovieTrailer
    let didEnd: @MainActor () -> Void
    let didFail: @MainActor () -> Void
    @Environment(\.openURL) private var openURL

    static var appLanguageCode: String {
        MovieContentLocale(effectiveLocale: .current).languageCode
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(didEnd: didEnd, didFail: didFail) { openURL($0) }
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.preferences.isElementFullscreenEnabled = true
        configuration.websiteDataStore = .nonPersistent()
        configuration.userContentController.add(context.coordinator, name: TrailerPage.channel)
        let view = PlayerWebView(frame: .zero, configuration: configuration)
        view.navigationDelegate = context.coordinator
        view.uiDelegate = context.coordinator
        view.isOpaque = false
        view.backgroundColor = .black
        view.scrollView.isScrollEnabled = false
        view.scrollView.contentInsetAdjustmentBehavior = .never
        let page = TrailerPage(
            trailer: trailer,
            languageCode: Self.appLanguageCode,
            bundleID: Bundle.main.bundleIdentifier ?? ""
        )
        view.loadHTMLString(page.html, baseURL: URL(string: page.origin))
        return view
    }

    func updateUIView(_: WKWebView, context _: Context) {}

    static func dismantleUIView(_ view: WKWebView, coordinator _: Coordinator) {
        view.configuration.userContentController.removeScriptMessageHandler(forName: TrailerPage.channel)
        view.stopLoading()
        view.loadHTMLString("", baseURL: nil)
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        private let didEnd: @MainActor () -> Void
        private let didFail: @MainActor () -> Void
        private let open: @MainActor (URL) -> Void

        init(
            didEnd: @escaping @MainActor () -> Void,
            didFail: @escaping @MainActor () -> Void,
            open: @escaping @MainActor (URL) -> Void
        ) {
            self.didEnd = didEnd
            self.didFail = didFail
            self.open = open
        }

        func userContentController(_: WKUserContentController, didReceive message: WKScriptMessage) {
            switch (message.body as? String).flatMap(TrailerPage.Event.init) {
                case .ended: didEnd()
                case .failed: didFail()
                case nil: break
            }
        }

        func webViewWebContentProcessDidTerminate(_: WKWebView) {
            didFail()
        }

        /// The player's links, such as YouTube's logo, open outside the page.
        func webView(
            _: WKWebView,
            createWebViewWith _: WKWebViewConfiguration,
            for action: WKNavigationAction,
            windowFeatures _: WKWindowFeatures
        ) -> WKWebView? {
            if let url = action.request.url { open(url) }
            return nil
        }

        func webView(
            _: WKWebView,
            decidePolicyFor action: WKNavigationAction
        ) async -> WKNavigationActionPolicy {
            guard action.navigationType == .linkActivated, let url = action.request.url else { return .allow }
            open(url)
            return .cancel
        }
    }
}

/// Dragging the video's time bar must not go back to the previous screen.
/// Going back from the screen's edge still works.
private final class PlayerWebView: WKWebView {
    private weak var goBackGesture: UIGestureRecognizer?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        goBackGesture?.isEnabled = true
        goBackGesture = window == nil ? nil : navigationController?.interactiveContentPopGestureRecognizer
        goBackGesture?.isEnabled = false
    }

    private var navigationController: UINavigationController? {
        sequence(first: self as UIResponder, next: \.next)
            .lazy.compactMap { ($0 as? UIViewController)?.navigationController }.first
    }
}
