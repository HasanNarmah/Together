import CoreLocation

enum LocationUpdate: Equatable, Sendable {
    case location(Coordinate)
    case denied
    case unavailable
}

protocol LocationProviding: Sendable {
    /// Emits location updates while the stream is being iterated.
    /// Authorisation is requested the first time iteration begins.
    func updates() -> AsyncStream<LocationUpdate>
}

struct DeviceLocationProvider: LocationProviding {
    func updates() -> AsyncStream<LocationUpdate> {
        AsyncStream { continuation in
            let task = Task {
                let session = CLServiceSession(authorization: .whenInUse)
                do {
                    for try await update in CLLocationUpdate.liveUpdates() {
                        if update.authorizationDenied || update.authorizationDeniedGlobally {
                            continuation.yield(.denied)
                        } else if let location = update.location {
                            continuation.yield(.location(Coordinate(location.coordinate)))
                        }
                    }
                } catch {
                    continuation.yield(.unavailable)
                }
                withExtendedLifetime(session) {}
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

/// Fixed location used by previews, tests and the simulator-free demo.
struct StaticLocationProvider: LocationProviding {
    var update: LocationUpdate

    func updates() -> AsyncStream<LocationUpdate> {
        AsyncStream { continuation in
            continuation.yield(update)
            continuation.finish()
        }
    }
}
