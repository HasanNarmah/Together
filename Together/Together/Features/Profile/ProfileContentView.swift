import SwiftUI

/// Shared layout for the signed-in user's profile and other users' profiles.
struct ProfileContentView: View {
    let viewModel: ProfileViewModel

    var body: some View {
        PhaseView(phase: viewModel.phase, retry: { await viewModel.load() }) {
            if let user = viewModel.user {
                List {
                    ProfileHeader(user: user, showsEmail: viewModel.isOwnProfile)
                        .listRowSeparator(.hidden)

                    Section {
                        if viewModel.posts.isEmpty {
                            Text("No events found")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 32)
                                .listRowSeparator(.hidden)
                        } else {
                            ForEach(viewModel.posts) { post in
                                PostRow(
                                    post: post,
                                    currentUserID: viewModel.currentUserID,
                                    onReact: { reaction in Task { await viewModel.toggle(reaction, on: post) } },
                                    onDelete: { Task { await viewModel.delete(post) } }
                                )
                            }
                        }
                    } header: {
                        Text("Posts")
                            .font(.title2.bold())
                            .foregroundStyle(Color.accentColor)
                            .textCase(nil)
                    }
                }
                .listStyle(.plain)
                .refreshable { await viewModel.load() }
                .animation(.default, value: viewModel.posts)
            }
        }
    }
}

private struct ProfileHeader: View {
    let user: User
    let showsEmail: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 16) {
                AvatarView(url: user.avatarURL, size: 100)
                VStack(alignment: .leading, spacing: 4) {
                    Text(user.username)
                        .font(.title.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if showsEmail {
                        Text(user.email)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    if user.accountType == .organisation {
                        Label(user.accountType.title, systemImage: "building.2")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if !user.bio.isEmpty {
                Text(user.bio)
                    .font(.subheadline)
            }
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }
}
