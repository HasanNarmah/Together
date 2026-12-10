import PhotosUI
import SwiftUI

struct EditProfileView: View {
    @Environment(\.dependencies) private var dependencies
    @Environment(SessionStore.self) private var session
    @Environment(\.dismiss) private var dismiss

    @State private var username = ""
    @State private var bio = ""
    @State private var photoSelection: PhotosPickerItem?
    @State private var newAvatarData: Data?
    @State private var removesAvatar = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    private var user: User? { session.currentUser }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        avatar
                        Spacer()
                    }
                    .listRowBackground(Color.clear)

                    PhotosPicker("Choose Photo", selection: $photoSelection, matching: .images)
                    if user?.avatarURL != nil || newAvatarData != nil {
                        Button("Remove Photo", role: .destructive) {
                            photoSelection = nil
                            newAvatarData = nil
                            removesAvatar = true
                        }
                    }
                }

                Section("Username") {
                    TextField("Username", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section {
                    TextField("Tell people who you are or who you're looking for", text: $bio, axis: .vertical)
                        .lineLimit(3...6)
                } header: {
                    Text("Bio")
                } footer: {
                    Text("\(bio.count)/160")
                }

                if let errorMessage {
                    Section { InlineErrorText(message: errorMessage) }
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Save", action: save)
                            .disabled(username.isEmpty || bio.count > 160)
                    }
                }
            }
            .onAppear {
                username = user?.username ?? ""
                bio = user?.bio ?? ""
            }
            .onChange(of: photoSelection) {
                Task { await loadPhoto() }
            }
        }
        .interactiveDismissDisabled(isSaving)
    }

    @ViewBuilder
    private var avatar: some View {
        if let newAvatarData, let image = UIImage(data: newAvatarData) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 100, height: 100)
                .clipShape(.circle)
        } else {
            AvatarView(url: removesAvatar ? nil : user?.avatarURL, size: 100)
        }
    }

    private func loadPhoto() async {
        guard let photoSelection else { return }
        do {
            guard let data = try await photoSelection.loadTransferable(type: Data.self) else {
                throw AppError.imageProcessingFailed
            }
            newAvatarData = try await ImageProcessor.preparedJPEGData(from: data, maxPixelSize: 600)
            removesAvatar = false
        } catch {
            errorMessage = error.userMessage
        }
    }

    private func save() {
        guard let user else { return }
        isSaving = true
        errorMessage = nil
        let update = ProfileUpdate(
            username: username,
            bio: bio,
            newAvatarData: newAvatarData,
            removesAvatar: removesAvatar
        )
        Task {
            defer { isSaving = false }
            do {
                let updated = try await dependencies.users.updateProfile(update, for: user.id)
                session.didUpdate(updated)
                dismiss()
            } catch {
                errorMessage = error.userMessage
            }
        }
    }
}

#Preview {
    EditProfileView()
        .environment(SessionStore.preview())
}
