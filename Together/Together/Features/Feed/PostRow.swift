import SwiftUI

struct PostRow: View {
    let post: Post
    let currentUserID: User.ID
    let onReact: (Reaction) -> Void
    let onDelete: () -> Void

    @State private var isConfirmingDelete = false

    private var isOwnPost: Bool { post.authorID == currentUserID }
    private var currentReaction: Reaction? { post.reaction(of: currentUserID) }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AvatarView(url: post.authorAvatarURL, size: 36)

            VStack(alignment: .leading, spacing: 8) {
                header

                if !post.text.isEmpty {
                    Text(post.text)
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let imageURL = post.imageURL {
                    RemoteImage(url: imageURL)
                        .frame(maxWidth: .infinity)
                        .frame(height: 220)
                        .clipShape(.rect(cornerRadius: 10))
                        .accessibilityLabel("Photo attached to post")
                }

                reactions
            }
        }
        .padding(.vertical, 8)
        .confirmationDialog("Delete this post?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Delete Post", role: .destructive, action: onDelete)
        } message: {
            Text("This can't be undone.")
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(post.authorUsername)
                        .font(.headline)
                    if post.authorAccountType == .organisation {
                        Image(systemName: "building.2.crop.circle.fill")
                            .foregroundStyle(Color.accentColor)
                            .accessibilityLabel("Organisation")
                    }
                }
                Text(post.createdAt, format: .dateTime.day().month(.defaultDigits).year().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if isOwnPost {
                Button {
                    isConfirmingDelete = true
                } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(.red)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Delete post")
            }
        }
    }

    private var reactions: some View {
        HStack(spacing: 24) {
            ReactionButton(
                systemImage: "hand.thumbsup",
                count: post.likeCount,
                isSelected: currentReaction == .like,
                label: "Like"
            ) { onReact(.like) }

            ReactionButton(
                systemImage: "hand.thumbsdown",
                count: post.dislikeCount,
                isSelected: currentReaction == .dislike,
                label: "Dislike"
            ) { onReact(.dislike) }
        }
        .padding(.top, 2)
    }
}

private struct ReactionButton: View {
    let systemImage: String
    let count: Int
    let isSelected: Bool
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: isSelected ? "\(systemImage).fill" : systemImage)
                    .contentTransition(.symbolEffect(.replace))
                Text(count, format: .number)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }
            .foregroundStyle(Color.accentColor)
        }
        .buttonStyle(.borderless)
        .sensoryFeedback(.selection, trigger: isSelected)
        .accessibilityLabel(label)
        .accessibilityValue("\(count)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    List {
        PostRow(
            post: SampleData.previewPost,
            currentUserID: "lviv-aid",
            onReact: { _ in },
            onDelete: {}
        )
    }
    .listStyle(.plain)
}
