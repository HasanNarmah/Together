import MapKit
import Observation
import SwiftUI

@MainActor
@Observable
final class NearbyViewModel {
    static let defaultRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 48.8, longitude: 31.2),
        span: MKCoordinateSpan(latitudeDelta: 9, longitudeDelta: 14)
    )

    private(set) var places: [Place] = []
    private(set) var userLocation: Coordinate?
    private(set) var isLocationDenied = false
    var visibleKinds: Set<PlaceKind> = Set(PlaceKind.allCases)
    var selectedPlaceID: Place.ID?
    var cameraPosition: MapCameraPosition = .region(NearbyViewModel.defaultRegion)
    var mapCenter: Coordinate = Coordinate(NearbyViewModel.defaultRegion.center)
    var errorMessage: String?

    let currentUserID: User.ID
    private let repository: any NearbyRepository
    private let locationProvider: any LocationProviding
    private let advisor: SafeLocationAdvisor
    /// Ignore GPS jitter below this distance to avoid needless recomputation.
    private let minimumLocationChangeMeters: Double = 50

    init(
        repository: any NearbyRepository,
        locationProvider: any LocationProviding,
        currentUserID: User.ID,
        advisor: SafeLocationAdvisor = SafeLocationAdvisor()
    ) {
        self.repository = repository
        self.locationProvider = locationProvider
        self.currentUserID = currentUserID
        self.advisor = advisor
    }

    var visiblePlaces: [Place] {
        places.filter { visibleKinds.contains($0.kind) }
    }

    var selectedPlace: Place? {
        guard let selectedPlaceID else { return nil }
        return places.first { $0.id == selectedPlaceID }
    }

    var safeSuggestions: [RankedPlace] {
        guard let userLocation else { return [] }
        return advisor.suggestions(from: userLocation, in: places)
    }

    var currentUnsafeZone: Place? {
        guard let userLocation else { return nil }
        return advisor.unsafeZone(containing: userLocation, in: places)
    }

    func distance(to place: Place) -> Double? {
        userLocation.map { $0.distance(to: place.coordinate) }
    }

    func toggle(_ kind: PlaceKind) {
        if visibleKinds.contains(kind) {
            visibleKinds.remove(kind)
        } else {
            visibleKinds.insert(kind)
        }
    }

    /// Keeps the map in sync with the repository, including live updates.
    func observePlaces() async {
        do {
            for try await places in repository.placeUpdates() {
                self.places = places
            }
        } catch {
            errorMessage = error.userMessage
        }
    }

    func trackLocation(isAllowed: Bool) async {
        guard isAllowed else {
            userLocation = nil
            return
        }
        for await update in locationProvider.updates() {
            switch update {
            case .location(let coordinate):
                isLocationDenied = false
                if let current = userLocation,
                   current.distance(to: coordinate) < minimumLocationChangeMeters {
                    continue
                }
                userLocation = coordinate
            case .denied:
                isLocationDenied = true
                userLocation = nil
            case .unavailable:
                userLocation = nil
            }
        }
    }

    func focus(on place: Place) {
        selectedPlaceID = place.id
        withAnimation {
            cameraPosition = .region(MKCoordinateRegion(
                center: place.coordinate.clLocationCoordinate,
                latitudinalMeters: 60_000,
                longitudinalMeters: 60_000
            ))
        }
    }

    func reportUnsafeArea(title: String, details: String, at coordinate: Coordinate) async -> Bool {
        do {
            let report = UnsafeAreaReport(title: title, details: details, coordinate: coordinate)
            let place = try await repository.reportUnsafeArea(report, by: currentUserID)
            visibleKinds.insert(.unsafe)
            focus(on: place)
            return true
        } catch {
            errorMessage = error.userMessage
            return false
        }
    }
}
