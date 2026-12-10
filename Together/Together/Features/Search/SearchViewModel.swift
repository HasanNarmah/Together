import Observation

@MainActor
@Observable
final class SearchViewModel {
    var query = ""
    private(set) var results: [User] = []
    private(set) var isSearching = false
    private(set) var errorMessage: String?

    let currentUserID: User.ID
    private let repository: any UserRepository

    init(repository: any UserRepository, currentUserID: User.ID) {
        self.repository = repository
        self.currentUserID = currentUserID
    }

    var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Debounces typing, then searches. Cancelled automatically when the query changes.
    func search(debounce: Duration = .milliseconds(300)) async {
        let query = trimmedQuery
        guard !query.isEmpty else {
            results = []
            errorMessage = nil
            return
        }

        do {
            try await Task.sleep(for: debounce)
            isSearching = true
            defer { isSearching = false }
            results = try await repository.searchUsers(matching: query, excluding: currentUserID)
            errorMessage = nil
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.userMessage
        }
    }
}
