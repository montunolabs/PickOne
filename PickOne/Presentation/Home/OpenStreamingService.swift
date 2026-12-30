import SwiftUI
import UIKit

extension StreamingServiceLink {
    func hint(service: String, title: String) -> Text {
        searchesOnTheWeb
            ? Text("Opens \(service) to search for \(title)")
            : Text("Opens \(service)")
    }
}

extension OpenURLAction {
    /// Opens the service's app when only the app can search, and its website when
    /// the app is not installed.
    @MainActor
    func callAsFunction(_ link: StreamingServiceLink) {
        guard let websiteURL = link.websiteURL else {
            self(link.url)
            return
        }
        Task { @MainActor in
            let openedApp = await UIApplication.shared.open(link.url, options: [.universalLinksOnly: true])
            if !openedApp { self(websiteURL) }
        }
    }
}
