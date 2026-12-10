import SwiftUI

struct FeedView: View {
    let currentUserID: User.ID

    @Environment(\.dependencies) private var dependencies
    @State private var viewModel: FeedViewModel?
    @State private var isComposing = false

    var body: some View {
        NavigationStack {
            Group {
                if let viewModel {
                    content(viewModel)
                } else {
                    ProgressView()
                }
            }
            .navigationTitle("Events")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        ConversationsView(currentUserID: currentUserID)
                    } label: {
                        Image(systemName: "bubble.left.fill")
                    }
                    .accessibilityLabel("Messages")
                }
            }
            .overlay(alignment: .bottomTrailing) {
                FloatingActionButton(systemImage: "plus", accessibilityLabel: "New post") {
                    isComposing = true
                }
                .padding(20)
            }
            .sheet(isPresented: $isComposing) {
                CreatePostView { post in
                    viewModel?.didCreate(post)
                }
            }
        }
        .task {
            if viewModel == nil {
                viewModel = FeedViewModel(repository: dependencies.posts, currentUserID: currentUserID)
            }
            await viewModel?.loadIfNeeded()
        }
    }

    private func content(_ viewModel: FeedViewModel) -> some View {
        @Bindable var viewModel = viewModel

        return PhaseView(phase: viewModel.phase, retry: { await viewModel.refresh() }) {
            List {
                ForEach(viewModel.posts) { post in
                    PostRow(
                        post: post,
                        currentUserID: viewModel.currentUserID,
                        onReact: { reaction in Task { await viewModel.toggle(reaction, on: post) } },
                        onDelete: { Task { await viewModel.delete(post) } }
                    )
                    .task { await viewModel.loadMoreIfNeeded(after: post) }
                }
                if viewModel.isLoadingMore {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .listRowSeparator(.hidden)
                }
            }
            .listStyle(.plain)
            .contentMargins(.bottom, 88, for: .scrollContent)
            .refreshable { await viewModel.refresh() }
            .overlay {
                if viewModel.posts.isEmpty {
                    ContentUnavailableView(
                        "No events yet",
                        systemImage: "rectangle.stack",
                        description: Text("Posts from people and organisations will appear here.")
                    )
                }
            }
            .animation(.default, value: viewModel.posts)
        }
        .errorAlert($viewModel.errorMessage)
    }
}

#Preview {
    FeedView(currentUserID: SampleData.previewUser.id)
        .environment(SessionStore.preview())
}
