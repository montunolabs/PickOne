import SwiftUI

@MainActor
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    let showsDoneButton: Bool

    init(showsDoneButton: Bool = true) {
        self.showsDoneButton = showsDoneButton
    }

    private var versionText: String {
        let version = Bundle.main.object(
            forInfoDictionaryKey: "CFBundleShortVersionString"
        ) as? String ?? "—"
        let build = Bundle.main.object(
            forInfoDictionaryKey: "CFBundleVersion"
        ) as? String ?? "—"
        return String(localized: "Version \(version) (\(build))")
    }

    var body: some View {
        Group {
            if showsDoneButton {
                NavigationStack {
                    content
                        .toolbar { doneToolbar }
                }
            } else {
                content
            }
        }
    }

    private var content: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image("PilotIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 96)
                    .clipShape(.rect(cornerRadius: 22))
                    .accessibilityHidden(true)

                VStack(spacing: 6) {
                    Text(verbatim: AppConfiguration.displayName)
                        .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    Text(versionText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                CardSection(title: "Where the data comes from") {
                    Text(
                        "This product uses the TMDB API but is not endorsed or certified by TMDB."
                    )
                    .foregroundStyle(.secondary)
                    Text(
                        "Streaming availability data is provided by JustWatch."
                    )
                    .foregroundStyle(.secondary)
                    Image("TMDBLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 120, maxHeight: 80)
                        .accessibilityLabel("The Movie Database")
                }

                NavigationLink {
                    PrivacyView()
                } label: {
                    Label("Privacy", systemImage: "hand.raised")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .cardBackground()
                }

                if let tmdbURL = URL(string: "https://www.themoviedb.org") {
                    Link(destination: tmdbURL) {
                        Label("Visit The Movie Database", systemImage: "arrow.up.right.square")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .cardBackground()
                    }
                }
            }
            .padding(ScreenStyle.margin)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ToolbarContentBuilder
    private var doneToolbar: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button("Done") {
                dismiss()
            }
        }
    }
}
