import Foundation

struct MockNearbyRepository: NearbyRepository {
    let backend: MockBackend
    var latency: SimulatedLatency = .realistic

    func places() async throws -> [Place] {
        try await latency.wait()
        return await backend.read { Array($0.places.values) }
    }

    func placeUpdates() -> AsyncThrowingStream<[Place], Error> {
        backend.observe { state in
            state.places.values.sorted { $0.name < $1.name }
        }
    }

    func reportUnsafeArea(_ report: UnsafeAreaReport, by userID: User.ID) async throws -> Place {
        let title = report.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, title.count <= 80 else { throw AppError.invalidReport }
        try await latency.wait()

        let details = String(report.details.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500))
        return try await backend.write { state in
            _ = try state.requireUser(userID)
            let place = Place(
                id: UUID().uuidString,
                name: title,
                kind: .unsafe,
                coordinate: report.coordinate,
                radiusMeters: report.radiusMeters,
                details: details,
                source: .community,
                reportedBy: userID,
                updatedAt: .now
            )
            state.places[place.id] = place
            return place
        }
    }
}
