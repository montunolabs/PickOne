import SwiftUI

@MainActor
struct StreamingServiceLogo: View {
    @ScaledMetric(relativeTo: .body) private var scaledSize = 44.0
    let service: StreamingService
    let imagePipeline: ImagePipeline
    @State private var logo: UIImage?

    private var size: CGFloat {
        min(scaledSize, 64)
    }

    var body: some View {
        ZStack {
            Color(.tertiarySystemFill)
            if let logo {
                Image(uiImage: logo).resizable().scaledToFill()
            } else {
                Text(verbatim: String(service.displayName.prefix(1)))
                    .font(.system(size: size * 0.4, weight: .bold))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: 12))
        .accessibilityHidden(true)
        .task(id: service.logoPath) {
            guard let url = ImageURLBuilder.providerLogoURL(path: service.logoPath) else { return }
            logo = try? await imagePipeline.loadImage(from: url)
        }
    }
}

struct SelectionMark: View {
    let isSelected: Bool

    var body: some View {
        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
            .font(.title2)
            .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
            .accessibilityHidden(true)
    }
}

/// A service in a list. The whole row toggles it.
@MainActor
struct StreamingServiceRow: View {
    let service: StreamingService
    let isSelected: Bool
    let imagePipeline: ImagePipeline
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 14) {
                StreamingServiceLogo(service: service, imagePipeline: imagePipeline)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: service.displayName)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.primary)
                    if service.isFree {
                        Text("Free")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                SelectionMark(isSelected: isSelected)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: service.displayName))
        .accessibilityValue(service.isFree ? Text("Free") : Text(verbatim: ""))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("streaming-service-\(service.providerID)")
    }
}

/// Every service of the region, filtered by the viewer's search.
@MainActor
struct StreamingServiceRows: View {
    let services: [StreamingService]
    let query: String
    let selectedProviderIDs: Set<Int>
    let imagePipeline: ImagePipeline
    let toggle: (StreamingService) -> Void

    var body: some View {
        let matches = StreamingServicesViewModel.matches(query, in: services)
        if matches.isEmpty {
            Text("That service isn't on the list for your country.")
                .foregroundStyle(.secondary)
        } else {
            ForEach(matches, id: \.providerID) { service in
                StreamingServiceRow(
                    service: service,
                    isSelected: selectedProviderIDs.contains(service.providerID),
                    imagePipeline: imagePipeline,
                    toggle: { toggle(service) }
                )
            }
        }
    }
}

/// Takes the place of the services, below the country, when they cannot be loaded.
@MainActor
struct StreamingServicesFailureView: View {
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 6) {
                Text("Couldn't load services")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text("Check your connection and try again.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            Button(action: retry) {
                Text("Try again").font(.headline).frame(maxWidth: .infinity)
            }
            .primaryAction()
        }
        .frame(maxWidth: .infinity)
    }
}

/// Shows the services once they are known, with a way out when they are not.
@MainActor
struct StreamingServicesContent<Content: View>: View {
    let model: StreamingServicesViewModel
    let region: ViewingRegion
    @ViewBuilder let content: (StreamingServiceCatalog) -> Content

    var body: some View {
        Group {
            switch model.state {
                case .loading:
                    ProgressView("Loading services…")
                        .frame(maxWidth: .infinity, minHeight: 240)
                case .failed:
                    StreamingServicesFailureView { Task { await model.load(region: region) } }
                        .padding(16)
                        .cardBackground()
                case let .loaded(catalog):
                    content(catalog)
            }
        }
        .task(id: region) { await model.load(region: region) }
    }
}
