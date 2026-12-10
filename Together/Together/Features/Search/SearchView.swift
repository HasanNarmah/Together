import SwiftUI

struct SearchView: View {
    let currentUserID: User.ID

    @Environment(\.dependencies) private var dependencies
    @State private var viewModel: SearchViewModel?

    var body: some View {
        NavigationStack {
            Group {
                if let viewModel {
                    content(viewModel)
                } else {
                    // The task below only runs once this branch renders something.
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .navigationTitle("Search")
            .navigationDestination(for: User.self) { user in
                UserProfileView(userID: user.id, currentUserID: currentUserID)
            }
        }
        .task {
            if viewModel == nil {
                viewModel = SearchViewModel(repository: dependencies.users, currentUserID: currentUserID)
            }
        }
    }

    private func content(_ viewModel: SearchViewModel) -> some View {
        @Bindable var viewModel = viewModel

        return List(viewModel.results) { user in
            NavigationLink(value: user) {
                UserRow(user: user)
            }
        }
        .listStyle(.plain)
        .searchable(text: $viewModel.query, prompt: "Search people and organisations")
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        .task(id: viewModel.query) { await viewModel.search() }
        .overlay {
            if viewModel.trimmedQuery.isEmpty {
                ContentUnavailableView(
                    "Find people",
                    systemImage: "person.2",
                    description: Text("Search by username to reconnect with family, friends and communities.")
                )
            } else if let message = viewModel.errorMessage {
                ContentUnavailableView("Search unavailable", systemImage: "wifi.exclamationmark", description: Text(message))
            } else if viewModel.results.isEmpty && !viewModel.isSearching {
                ContentUnavailableView.search(text: viewModel.trimmedQuery)
            }
        }
    }
}

struct UserRow: View {
    let user: User

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(url: user.avatarURL, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(user.username)
                    .font(.body)
                if user.accountType == .organisation {
                    Text(user.accountType.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    SearchView(currentUserID: SampleData.previewUser.id)
}
