import SwiftUI

/// GDPR controls (NFR2): tracking opt-outs, data export and account deletion (FR11).
struct PrivacySettingsView: View {
    @Environment(\.dependencies) private var dependencies
    @Environment(SessionStore.self) private var session
    @Environment(\.dismiss) private var dismiss

    @State private var settings = PrivacySettings()
    @State private var exportURL: URL?
    @State private var isPreparingExport = false
    @State private var isConfirmingDeletion = false
    @State private var isDeleting = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Show me in search", isOn: $settings.isDiscoverableInSearch)
                    Toggle("Allow messages from anyone", isOn: $settings.allowsMessagesFromAnyone)
                } header: {
                    Text("Visibility")
                } footer: {
                    Text("When search is off, people can't find you by username. Existing conversations are unaffected.")
                }

                Section {
                    Toggle("Use my location", isOn: $settings.allowsLocationServices)
                } header: {
                    Text("Location")
                } footer: {
                    Text("Your location is used on your device to suggest safe places. It isn't shared with other users.")
                }

                Section {
                    if let exportURL {
                        ShareLink(item: exportURL) {
                            Label("Share My Data", systemImage: "square.and.arrow.up")
                        }
                    } else {
                        Button(action: prepareExport) {
                            HStack {
                                Label("Download My Data", systemImage: "arrow.down.doc")
                                if isPreparingExport {
                                    Spacer()
                                    ProgressView()
                                }
                            }
                        }
                        .disabled(isPreparingExport)
                    }
                } header: {
                    Text("Your Data")
                } footer: {
                    Text("A copy of your profile, posts and the messages you've sent, in JSON format.")
                }

                Section {
                    Button(role: .destructive) {
                        isConfirmingDeletion = true
                    } label: {
                        HStack {
                            Text("Delete Account")
                            if isDeleting {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isDeleting)
                } footer: {
                    Text("Permanently deletes your account, posts, photos and conversations.")
                }
            }
            .navigationTitle("Privacy & Data")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                if let user = session.currentUser {
                    settings = user.privacy
                }
            }
            .onChange(of: settings) { oldValue, newValue in
                guard oldValue != newValue, newValue != session.currentUser?.privacy else { return }
                save(newValue, revertingTo: oldValue)
            }
            .confirmationDialog(
                "Delete your account?",
                isPresented: $isConfirmingDeletion,
                titleVisibility: .visible
            ) {
                Button("Delete Account", role: .destructive, action: deleteAccount)
            } message: {
                Text("This permanently removes your account and everything you've shared. It can't be undone.")
            }
            .errorAlert($errorMessage)
        }
        .interactiveDismissDisabled(isDeleting)
    }

    private func save(_ newSettings: PrivacySettings, revertingTo previous: PrivacySettings) {
        guard let userID = session.currentUser?.id else { return }
        Task {
            do {
                let updated = try await dependencies.users.updatePrivacy(newSettings, for: userID)
                session.didUpdate(updated)
            } catch {
                settings = previous
                errorMessage = error.userMessage
            }
        }
    }

    private func prepareExport() {
        guard let userID = session.currentUser?.id else { return }
        isPreparingExport = true
        Task {
            defer { isPreparingExport = false }
            do {
                let data = try await dependencies.users.exportPersonalData(for: userID)
                let url = URL.temporaryDirectory.appending(path: "Together-data.json")
                try data.write(to: url, options: [.atomic, .completeFileProtection])
                exportURL = url
            } catch {
                errorMessage = error.userMessage
            }
        }
    }

    private func deleteAccount() {
        isDeleting = true
        Task {
            defer { isDeleting = false }
            do {
                try await session.deleteAccount()
            } catch {
                errorMessage = error.userMessage
            }
        }
    }
}

#Preview {
    PrivacySettingsView()
        .environment(SessionStore.preview())
}
