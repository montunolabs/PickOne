import SwiftUI

/// The row in Movie Detail that opens the list of countries.
@MainActor
struct OtherCountriesRow: View {
    let data: OtherCountries

    var body: some View {
        NavigationLink {
            OtherCountriesView(data: data)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "globe")
                    .font(.title3)
                    .foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Available in other countries")
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                    ForEach(data.summary, id: \.self) { line in
                        Text(verbatim: line)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .cardBackground()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("other-countries")
    }
}

/// Every other country that includes the movie, the viewer's services first.
@MainActor
struct OtherCountriesView: View {
    @State private var service: String?
    @State private var query = ""
    let data: OtherCountries

    init(data: OtherCountries) {
        self.data = data
        _service = State(initialValue: data.viewerServices.first)
    }

    var body: some View {
        let countries = data.matches(query, service: service)
        List {
            if countries.isEmpty {
                Text("No other country with that name includes it.")
                    .foregroundStyle(.secondary)
            } else {
                Section {
                    ForEach(countries, id: \.region, content: row)
                } footer: {
                    Text("Availability data from JustWatch · may change")
                }
            }
        }
        .contentMargins(.top, 8, for: .scrollContent)
        // Another service starts from its first country.
        .id(service)
        .navigationTitle("Other countries")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .top) {
            if !data.viewerServices.isEmpty, !isSearching { filters }
        }
        .searchable(
            text: $query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text("Find a country")
        )
        .autocorrectionDisabled()
    }

    private var isSearching: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var filters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(data.viewerServices, id: \.self) { name in
                    filter(Text(verbatim: name), count: data.countries(including: name).count, value: name)
                }
                filter(Text("All services"), count: data.countries.count, value: nil)
            }
            .padding(.horizontal, ScreenStyle.margin)
            .padding(.vertical, 8)
        }
        .scrollIndicators(.hidden)
    }

    private func filter(_ name: Text, count: Int, value: String?) -> some View {
        let isSelected = service == value
        return Button { service = value } label: {
            HStack(spacing: 6) {
                name.fontWeight(.semibold)
                Text(count, format: .number).opacity(0.7)
            }
            .font(.subheadline)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background(
                isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.secondarySystemFill)),
                in: .capsule
            )
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func row(_ country: CountryAvailability) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: country.region.localizedName)
            if service == nil || isSearching {
                Text(verbatim: data.orderedServices(country).joined(separator: ", "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("country-\(country.region.code)")
    }
}
