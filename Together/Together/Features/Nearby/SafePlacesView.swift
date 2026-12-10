import SwiftUI

/// Suggests nearby places to move to that are clear of reported unsafe zones.
struct SafePlacesView: View {
    let suggestions: [RankedPlace]
    let hasLocation: Bool
    let isLocationAllowed: Bool
    let onSelect: (Place) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if !isLocationAllowed {
                    ContentUnavailableView(
                        "Location is turned off",
                        systemImage: "location.slash",
                        description: Text("Allow location in Profile › Privacy & Data to get suggestions near you.")
                    )
                } else if !hasLocation {
                    ContentUnavailableView(
                        "Finding your location",
                        systemImage: "location.magnifyingglass",
                        description: Text("Suggestions appear once your location is available.")
                    )
                } else if suggestions.isEmpty {
                    ContentUnavailableView(
                        "No safe places found",
                        systemImage: "mappin.slash",
                        description: Text("There are no known places outside reported unsafe areas.")
                    )
                } else {
                    List(suggestions) { suggestion in
                        Button {
                            onSelect(suggestion.place)
                        } label: {
                            SuggestionRow(suggestion: suggestion)
                        }
                        .tint(.primary)
                    }
                }
            }
            .navigationTitle("Safe places")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

private struct SuggestionRow: View {
    let suggestion: RankedPlace

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: suggestion.place.kind.systemImage)
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(suggestion.place.kind.tint, in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text(suggestion.place.name)
                    .font(.headline)
                Text(Measurement(value: suggestion.distanceMeters, unit: UnitLength.meters),
                     format: .measurement(width: .abbreviated, usage: .road))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
