import SwiftUI

/// Picks a recipient for a new conversation.
struct NewMessageView: View {
    let currentUserID: User.ID
    let onSelect: (User) -> Void

    @Environment(\.dependencies) private var dependencies
    @Environment(\.dismiss) private var dismiss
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
            .navigationTitle("New Message")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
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
            Button {
                onSelect(user)
            } label: {
                UserRow(user: user)
            }
            .tint(.primary)
        }
        .listStyle(.plain)
        .searchable(
            text: $viewModel.query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "To: username"
        )
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        .task(id: viewModel.query) { await viewModel.search() }
        .overlay {
            if !viewModel.trimmedQuery.isEmpty && viewModel.results.isEmpty && !viewModel.isSearching {
                ContentUnavailableView.search(text: viewModel.trimmedQuery)
            }
        }
    }
}
