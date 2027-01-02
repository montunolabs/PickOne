import SwiftUI

/// Home's title, which also chooses what the viewer feels like tonight. Removing
/// the choice takes one tap; changing it uses the same menu.
struct HomeMoodTitle: View {
    let mood: TonightMood?
    let select: @MainActor (TonightMood?) -> Void

    var body: some View {
        HStack(spacing: 0) {
            Menu {
                // Toggles, because a picker hides the title of its section.
                Section("What are you in the mood for?") {
                    option("Anything", systemImage: "sparkles", mood: nil)
                    ForEach(TonightMood.allCases, id: \.self) { mood in
                        option(mood.menuTitle, systemImage: mood.symbolName, mood: mood)
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Text(mood?.title ?? "Tonight")
                        .font(.system(.title, design: .serif, weight: .semibold))
                        .foregroundStyle(Color.primary)
                    if mood == nil {
                        HomeMoodCircle(systemName: "chevron.down")
                    }
                }
                .contentShape(.rect)
            }
            .accessibilityLabel(Text(mood?.title ?? "Tonight"))
            .accessibilityHint(Text("What are you in the mood for?"))
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("home-mood-menu")

            if mood != nil {
                Button {
                    select(nil)
                } label: {
                    HomeMoodCircle(systemName: "xmark")
                        .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                        .contentShape(.rect)
                }
                .accessibilityLabel(Text("Back to anything"))
                .accessibilityIdentifier("home-mood-clear")
            }
        }
        .buttonStyle(.plain)
        .fixedSize()
    }

    private func option(
        _ title: LocalizedStringKey,
        systemImage: String,
        mood option: TonightMood?
    ) -> some View {
        Toggle(title, systemImage: systemImage, isOn: Binding(
            get: { mood == option },
            set: { _ in select(option) }
        ))
    }
}

private struct HomeMoodCircle: View {
    @ScaledMetric(relativeTo: .title) private var size = 26.0
    let systemName: String

    var body: some View {
        // As text, because with large text iPhone Duo's toolbar keeps only the
        // image of a button, and the title next to it disappears.
        Text(Image(systemName: systemName))
            .font(.caption.weight(.bold))
            .foregroundStyle(.tint)
            .frame(width: size, height: size)
            .background(.tint.opacity(0.15), in: .circle)
            .accessibilityHidden(true)
    }
}

extension TonightMood {
    var title: LocalizedStringKey {
        switch self {
            case .laugh: "Funny"
            case .scare: "Scary"
            case .tension: "Suspense"
            case .action: "Action-packed"
            case .romance: "Romantic"
            case .newRelease: "New releases"
            case .short: "Short"
        }
    }

    var menuTitle: LocalizedStringKey {
        self == .short ? "Short · under 100 min" : title
    }

    var symbolName: String {
        switch self {
            case .laugh: "face.smiling"
            case .scare: "moon.stars"
            case .tension: "magnifyingglass"
            case .action: "flame"
            case .romance: "heart"
            case .newRelease: "calendar"
            case .short: "clock"
        }
    }

    /// Why Home shows older movies than usual, in one line: the title
    /// already names the mood. `service` is the only selected one.
    func earlierReleasesNotice(service: String?) -> String {
        let place = service ?? String(localized: "your services")
        return self == .newRelease
            ? String(localized: "Few new releases on \(place): showing the last year.")
            : String(localized: "Few recent ones on \(place): showing other years too.")
    }

    var emptyTitle: LocalizedStringKey {
        self == .newRelease ? "No new releases right now" : "Nothing fits right now"
    }

    var emptyMessage: LocalizedStringKey {
        self == .newRelease
            ? "Your services have no unseen movie released in the last year that we can recommend."
            : "Your services have no unseen movie of this kind that we can recommend."
    }
}
