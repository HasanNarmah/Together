import Foundation

struct RankedPlace: Identifiable, Hashable, Sendable {
    let place: Place
    let distanceMeters: Double

    var id: Place.ID { place.id }
}

/// Suggests places a user could move to, avoiding reported unsafe zones.
struct SafeLocationAdvisor: Sendable {
    /// Extra clearance kept around an unsafe zone's reported radius.
    var safetyBufferMeters: Double = 5_000

    func unsafeZone(containing coordinate: Coordinate, in places: [Place]) -> Place? {
        places
            .filter { $0.kind == .unsafe }
            .first { zone in
                coordinate.distance(to: zone.coordinate) <= (zone.radiusMeters ?? 0)
            }
    }

    func suggestions(from origin: Coordinate, in places: [Place], limit: Int = 5) -> [RankedPlace] {
        let unsafeZones = places.filter { $0.kind == .unsafe }

        return places
            .filter(\.kind.isSafeDestination)
            .filter { candidate in
                unsafeZones.allSatisfy { zone in
                    let clearance = (zone.radiusMeters ?? 0) + safetyBufferMeters
                    return candidate.coordinate.distance(to: zone.coordinate) > clearance
                }
            }
            .map { RankedPlace(place: $0, distanceMeters: origin.distance(to: $0.coordinate)) }
            .sorted { $0.distanceMeters < $1.distanceMeters }
            .prefix(limit)
            .map { $0 }
    }
}
