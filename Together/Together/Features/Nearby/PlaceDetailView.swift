import SwiftUI

struct PlaceDetailView: View {
    let place: Place
    let distanceMeters: Double?

    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label(place.kind.title, systemImage: place.kind.systemImage)
                        .foregroundStyle(place.kind.tint)
                    if !place.details.isEmpty {
                        Text(place.details)
                    }
                    if let distanceMeters {
                        LabeledContent("Distance") {
                            Text(Measurement(value: distanceMeters, unit: UnitLength.meters),
                                 format: .measurement(width: .abbreviated, usage: .road))
                        }
                    }
                    if let radius = place.radiusMeters {
                        LabeledContent("Affected radius") {
                            Text(Measurement(value: radius, unit: UnitLength.meters),
                                 format: .measurement(width: .abbreviated, usage: .road))
                        }
                    }
                }

                Section {
                    LabeledContent("Source", value: place.source.label)
                    LabeledContent("Updated") {
                        Text(place.updatedAt, format: .relative(presentation: .named))
                    }
                }

                if place.kind.isSafeDestination {
                    Section {
                        Button {
                            openDirections()
                        } label: {
                            Label("Get Directions", systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                        }
                    } footer: {
                        Text("Opens Apple Maps. Check routes against the latest official information before travelling.")
                    }
                }
            }
            .navigationTitle(place.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func openDirections() {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [
            URLQueryItem(name: "daddr", value: "\(place.coordinate.latitude),\(place.coordinate.longitude)"),
            URLQueryItem(name: "q", value: place.name)
        ]
        if let url = components?.url {
            openURL(url)
        }
    }
}

#Preview {
    PlaceDetailView(
        place: Place(
            id: "preview", name: "Lviv community shelter", kind: .shelter,
            coordinate: Coordinate(latitude: 49.84, longitude: 24.03), radiusMeters: nil,
            details: "Beds, showers and hot meals.", source: .sample, reportedBy: nil, updatedAt: .now
        ),
        distanceMeters: 1_200
    )
}
