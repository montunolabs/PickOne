import SwiftUI

/// The privacy policy in the app's language. Keep it in step with
/// `docs/app-store/privacy-policy.md`, the version published on the web.
struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                CardSection(title: "What stays on your iPhone") {
                    Text(
                        """
                        Your country, streaming services, ratings, Watchlist, picks and recent searches are stored \
                        on your iPhone. They may be part of your device backup. We never receive them.
                        """
                    )
                    .foregroundStyle(.secondary)
                }
                CardSection(title: "What leaves your iPhone") {
                    Text(
                        """
                        To find movies, the app asks The Movie Database (TMDB) directly. TMDB receives your \
                        searches, country and services, plus the genres, themes and movies the app looks up for \
                        you, and it can see your IP address.
                        """
                    )
                    .foregroundStyle(.secondary)
                    Text(
                        "When you open a movie in a streaming service, that service may receive the title."
                    )
                    .foregroundStyle(.secondary)
                    Text(
                        """
                        Watching a trailer loads YouTube's player, and nothing reaches YouTube until you tap. \
                        YouTube, from Google, then sees your IP address and the video. It may use cookies and \
                        show its own ads. The app deletes those cookies when the trailer closes.
                        """
                    )
                    .foregroundStyle(.secondary)
                    if let url = URL(string: "https://policies.google.com/privacy") {
                        Link("Google's privacy policy", destination: url)
                    }
                    if let url = URL(string: "https://www.youtube.com/t/terms") {
                        Link("YouTube's terms of service", destination: url)
                    }
                }
                CardSection(title: "What we don't do") {
                    Text(
                        "We have no accounts, analytics or tracking, we show no ads of our own, and we don't sell data."
                    )
                    .foregroundStyle(.secondary)
                }
                CardSection(title: "Delete your data") {
                    Text(
                        """
                        Delete the app to erase everything it stored on your iPhone. Copies in your backups last \
                        until you delete the backup.
                        """
                    )
                    .foregroundStyle(.secondary)
                }
                CardSection(title: "Contact") {
                    Text("Write to us through the support link on the app's App Store page.")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(ScreenStyle.margin)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Privacy")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { PrivacyView() }
}
