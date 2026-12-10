import CoreLocation

struct Coordinate: Codable, Hashable, Sendable {
    var latitude: Double
    var longitude: Double

    var clLocationCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    func distance(to other: Coordinate) -> CLLocationDistance {
        CLLocation(latitude: latitude, longitude: longitude)
            .distance(from: CLLocation(latitude: other.latitude, longitude: other.longitude))
    }
}

extension Coordinate {
    init(_ coordinate: CLLocationCoordinate2D) {
        self.init(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }
}

enum PlaceKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case unsafe
    case shelter
    case reliefCentre
    case medical
    case government

    var id: Self { self }

    var title: String {
        switch self {
        case .unsafe: "Unsafe"
        case .shelter: "Shelters"
        case .reliefCentre: "Relief"
        case .medical: "Medical"
        case .government: "Government"
        }
    }

    var systemImage: String {
        switch self {
        case .unsafe: "exclamationmark.triangle.fill"
        case .shelter: "house.fill"
        case .reliefCentre: "shippingbox.fill"
        case .medical: "cross.case.fill"
        case .government: "building.columns.fill"
        }
    }

    /// Places a displaced person can be directed towards.
    var isSafeDestination: Bool { self != .unsafe }
}

enum PlaceSource: String, Codable, Sendable {
    /// Bundled demonstration data. Never presented as real-world guidance.
    case sample
    /// Reported by a Together user.
    case community
    /// Supplied by a verified partner feed (future backend).
    case verifiedPartner

    var label: String {
        switch self {
        case .sample: "Sample data"
        case .community: "Reported by the community"
        case .verifiedPartner: "Verified partner"
        }
    }
}

struct Place: Identifiable, Codable, Hashable, Sendable {
    typealias ID = String

    let id: ID
    var name: String
    var kind: PlaceKind
    var coordinate: Coordinate
    /// Radius of the affected area for unsafe zones.
    var radiusMeters: Double?
    var details: String
    var source: PlaceSource
    var reportedBy: User.ID?
    var updatedAt: Date
}

struct UnsafeAreaReport: Sendable {
    var title: String
    var details: String
    var coordinate: Coordinate
    var radiusMeters: Double = 2_000
}
