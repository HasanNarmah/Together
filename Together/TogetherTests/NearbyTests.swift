import Testing
@testable import Together

struct NearbyTests {
    private let advisor = SafeLocationAdvisor(safetyBufferMeters: 5_000)

    private func place(_ id: String, _ kind: PlaceKind, _ lat: Double, _ lon: Double, radius: Double? = nil) -> Place {
        Place(
            id: id, name: id, kind: kind, coordinate: Coordinate(latitude: lat, longitude: lon),
            radiusMeters: radius, details: "", source: .sample, reportedBy: nil, updatedAt: .now
        )
    }

    @Test func suggestionsAreSortedByDistanceAndExcludeUnsafeZones() {
        let origin = Coordinate(latitude: 50.0, longitude: 30.0)
        let places = [
            place("danger", .unsafe, 50.1, 30.0, radius: 10_000),
            place("insideDanger", .shelter, 50.1, 30.01),
            place("near", .reliefCentre, 49.9, 30.0),
            place("far", .shelter, 49.0, 30.0)
        ]

        let suggestions = advisor.suggestions(from: origin, in: places)

        #expect(suggestions.map(\.place.id) == ["near", "far"])
    }

    @Test func detectsWhenUserIsInsideUnsafeZone() {
        let zone = place("zone", .unsafe, 50.0, 30.0, radius: 2_000)

        #expect(advisor.unsafeZone(containing: Coordinate(latitude: 50.005, longitude: 30.0), in: [zone]) == zone)
        #expect(advisor.unsafeZone(containing: Coordinate(latitude: 50.1, longitude: 30.0), in: [zone]) == nil)
    }

    @Test func reportedAreaAppearsInLiveUpdates() async throws {
        let environment = TestEnvironment.seeded()
        var updates = environment.nearby.placeUpdates().makeAsyncIterator()
        let initialCount = try await updates.next()?.count ?? 0

        let report = UnsafeAreaReport(title: "Bridge closed", details: "", coordinate: Coordinate(latitude: 49.8, longitude: 24.0))
        let place = try await environment.nearby.reportUnsafeArea(report, by: "demo")
        let updated = try await updates.next() ?? []

        #expect(updated.count == initialCount + 1)
        #expect(updated.contains(place))
        #expect(place.source == .community)
    }

    @Test func blankReportIsRejected() async {
        let environment = TestEnvironment.seeded()
        let report = UnsafeAreaReport(title: "  ", details: "", coordinate: Coordinate(latitude: 0, longitude: 0))

        await #expect(throws: AppError.invalidReport) {
            _ = try await environment.nearby.reportUnsafeArea(report, by: "demo")
        }
    }

    @MainActor
    @Test func viewModelComputesSuggestionsFromLocation() async {
        let environment = TestEnvironment.seeded()
        let lviv = Coordinate(latitude: 49.84, longitude: 24.03)
        let viewModel = NearbyViewModel(
            repository: environment.nearby,
            locationProvider: StaticLocationProvider(update: .location(lviv)),
            currentUserID: "demo"
        )

        await viewModel.trackLocation(isAllowed: true)
        let observation = Task { await viewModel.observePlaces() }
        while viewModel.places.isEmpty { await Task.yield() }
        observation.cancel()

        #expect(viewModel.userLocation == lviv)
        #expect(viewModel.currentUnsafeZone == nil)
        #expect(viewModel.safeSuggestions.first?.place.coordinate.distance(to: lviv) ?? .infinity < 10_000)
    }
}
