import MapKit
import SwiftUI

struct NearbyView: View {
    let currentUserID: User.ID

    @Environment(\.dependencies) private var dependencies
    @Environment(SessionStore.self) private var session
    @State private var viewModel: NearbyViewModel?
    @State private var isShowingSuggestions = false
    @State private var isReporting = false

    private var allowsLocation: Bool {
        session.currentUser?.privacy.allowsLocationServices ?? false
    }

    var body: some View {
        NavigationStack {
            Group {
                if let viewModel {
                    content(viewModel)
                } else {
                    ProgressView()
                }
            }
            .navigationTitle("Nearby")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        isShowingSuggestions = true
                    } label: {
                        Label("Safe places", systemImage: "figure.walk.motion")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isReporting = true
                    } label: {
                        Label("Report unsafe area", systemImage: "exclamationmark.bubble")
                    }
                }
            }
        }
        .task {
            if viewModel == nil {
                viewModel = NearbyViewModel(
                    repository: dependencies.nearby,
                    locationProvider: dependencies.location,
                    currentUserID: currentUserID
                )
            }
        }
    }

    private func content(_ viewModel: NearbyViewModel) -> some View {
        @Bindable var viewModel = viewModel

        return Map(position: $viewModel.cameraPosition, selection: $viewModel.selectedPlaceID) {
            if allowsLocation {
                UserAnnotation()
            }

            ForEach(viewModel.visiblePlaces) { place in
                if place.kind == .unsafe, let radius = place.radiusMeters {
                    MapCircle(center: place.coordinate.clLocationCoordinate, radius: radius)
                        .foregroundStyle(.red.opacity(0.18))
                        .stroke(.red.opacity(0.6), lineWidth: 1)
                }
                Marker(
                    place.kind == .unsafe ? "UNSAFE" : place.name,
                    systemImage: place.kind.systemImage,
                    coordinate: place.coordinate.clLocationCoordinate
                )
                .tint(place.kind.tint)
                .tag(place.id)
            }
        }
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapScaleView()
        }
        .onMapCameraChange(frequency: .onEnd) { context in
            viewModel.mapCenter = Coordinate(context.region.center)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            NearbyHeader(viewModel: viewModel, isLocationAllowed: allowsLocation)
        }
        .sheet(item: Binding(
            get: { viewModel.selectedPlace },
            set: { viewModel.selectedPlaceID = $0?.id }
        )) { place in
            PlaceDetailView(place: place, distanceMeters: viewModel.distance(to: place))
        }
        .sheet(isPresented: $isShowingSuggestions) {
            SafePlacesView(
                suggestions: viewModel.safeSuggestions,
                hasLocation: viewModel.userLocation != nil,
                isLocationAllowed: allowsLocation
            ) { place in
                isShowingSuggestions = false
                viewModel.focus(on: place)
            }
        }
        .sheet(isPresented: $isReporting) {
            ReportUnsafeAreaView(
                userLocation: viewModel.userLocation,
                mapCenter: viewModel.mapCenter
            ) { title, details, coordinate in
                await viewModel.reportUnsafeArea(title: title, details: details, at: coordinate)
            }
        }
        .errorAlert($viewModel.errorMessage)
        .task { await viewModel.observePlaces() }
        .task(id: allowsLocation) { await viewModel.trackLocation(isAllowed: allowsLocation) }
    }
}

private struct NearbyHeader: View {
    let viewModel: NearbyViewModel
    let isLocationAllowed: Bool

    var body: some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(PlaceKind.allCases) { kind in
                        FilterChip(
                            title: kind.title,
                            systemImage: kind.systemImage,
                            tint: kind.tint,
                            isOn: viewModel.visibleKinds.contains(kind)
                        ) {
                            viewModel.toggle(kind)
                        }
                    }
                }
                .padding(.horizontal)
            }

            if let zone = viewModel.currentUnsafeZone {
                Banner(
                    systemImage: "exclamationmark.triangle.fill",
                    text: "You appear to be inside an area reported as unsafe: \(zone.name).",
                    tint: .red
                )
            } else if isLocationAllowed && viewModel.isLocationDenied {
                Banner(
                    systemImage: "location.slash",
                    text: "Location access is off. Enable it in Settings to see safe places near you.",
                    tint: .orange
                )
            }

            if viewModel.places.contains(where: { $0.source == .sample }) {
                Text("Map shows sample data for demonstration only. Always follow official guidance.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
        .padding(.vertical, 8)
        .background(.bar)
    }
}

private struct FilterChip: View {
    let title: String
    let systemImage: String
    let tint: Color
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundStyle(isOn ? .white : tint)
                .background(isOn ? tint : tint.opacity(0.12), in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityHint("Shows or hides \(title.lowercased()) on the map")
    }
}

private struct Banner: View {
    let systemImage: String
    let text: String
    let tint: Color

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.footnote.weight(.medium))
            .foregroundStyle(tint)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tint.opacity(0.12), in: .rect(cornerRadius: 10))
            .padding(.horizontal)
    }
}

#Preview {
    NearbyView(currentUserID: SampleData.previewUser.id)
        .environment(SessionStore.preview())
}
