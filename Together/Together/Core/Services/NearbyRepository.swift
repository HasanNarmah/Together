import Foundation

/// Locations shown on the Nearby map (FR9).
///
/// A production implementation can merge a live conflict/relief data feed with
/// community reports; `placeUpdates()` lets the map refresh without user action.
protocol NearbyRepository: Sendable {
    func places() async throws -> [Place]
    /// Emits the full set of places immediately and again whenever it changes.
    func placeUpdates() -> AsyncThrowingStream<[Place], Error>
    func reportUnsafeArea(_ report: UnsafeAreaReport, by userID: User.ID) async throws -> Place
}
