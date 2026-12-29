import SwiftUI

/// Every country PickOne supports, with a search. Choosing one goes back.
@MainActor
struct ViewingRegionListView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    let selection: ViewingRegion
    let select: (ViewingRegion) -> Void

    var body: some View {
        let matches = ViewingRegion.matches(query)
        List {
            if matches.isEmpty {
                Text("That country isn't available yet.")
                    .foregroundStyle(.secondary)
            } else if query.isEmpty {
                Section { row(selection) }
                Section { ForEach(matches.filter { $0 != selection }, id: \.self, content: row) }
            } else {
                ForEach(matches, id: \.self, content: row)
            }
        }
        .navigationTitle("Country")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text("Find a country")
        )
        .autocorrectionDisabled()
    }

    private func row(_ region: ViewingRegion) -> some View {
        Button {
            select(region)
            dismiss()
        } label: {
            HStack {
                Text(verbatim: region.localizedName)
                    .foregroundStyle(Color.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if region == selection {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                        .foregroundStyle(.tint)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: region.localizedName))
        .accessibilityAddTraits(region == selection ? .isSelected : [])
        .accessibilityIdentifier("region-\(region.code)")
    }
}
