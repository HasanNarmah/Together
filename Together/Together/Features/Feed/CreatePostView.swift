import PhotosUI
import SwiftUI

struct CreatePostView: View {
    let onPosted: (Post) -> Void

    @Environment(\.dependencies) private var dependencies
    @Environment(SessionStore.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: CreatePostViewModel?
    @FocusState private var isEditorFocused: Bool

    var body: some View {
        NavigationStack {
            Group {
                if let viewModel {
                    editor(viewModel)
                } else {
                    // The task below only runs once this branch renders something.
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post", action: publish)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .disabled(!(viewModel?.canPost ?? false))
                }
            }
        }
        .interactiveDismissDisabled(viewModel?.isPosting ?? false)
        .task {
            if viewModel == nil {
                viewModel = CreatePostViewModel(repository: dependencies.posts)
            }
            isEditorFocused = true
        }
    }

    private func editor(_ viewModel: CreatePostViewModel) -> some View {
        @Bindable var viewModel = viewModel

        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                TextField("What's happening in your community?", text: $viewModel.text, axis: .vertical)
                    .focused($isEditorFocused)
                    .font(.body)

                if viewModel.isProcessingImage {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 200)
                } else if let data = viewModel.imageData, let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 220)
                        .clipShape(.rect(cornerRadius: 10))
                        .overlay(alignment: .topTrailing) {
                            Button(role: .destructive, action: viewModel.removePhoto) {
                                Image(systemName: "trash")
                                    .padding(8)
                                    .background(.ultraThinMaterial, in: .circle)
                            }
                            .padding(8)
                            .accessibilityLabel("Remove photo")
                        }
                }
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            HStack {
                PhotosPicker(selection: $viewModel.photoSelection, matching: .images) {
                    Image(systemName: "photo.on.rectangle")
                        .font(.title3)
                }
                .accessibilityLabel("Add photo")

                Spacer()

                if viewModel.remainingCharacters < 200 {
                    Text(viewModel.remainingCharacters, format: .number)
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(viewModel.remainingCharacters < 0 ? .red : .secondary)
                }

                if isEditorFocused {
                    Button("Done") { isEditorFocused = false }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(.bar)
        }
        .onChange(of: viewModel.photoSelection) {
            Task { await viewModel.loadSelectedPhoto() }
        }
        .errorAlert($viewModel.errorMessage)
    }

    private func publish() {
        guard let viewModel, let author = session.currentUser else { return }
        Task {
            if let post = await viewModel.publish(as: author) {
                onPosted(post)
                dismiss()
            }
        }
    }
}

#Preview {
    CreatePostView { _ in }
        .environment(SessionStore.preview())
}
