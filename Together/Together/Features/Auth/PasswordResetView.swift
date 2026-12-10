import SwiftUI

struct PasswordResetView: View {
    @Environment(\.dependencies) private var dependencies
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var isSending = false
    @State private var didSend = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                if didSend {
                    Section {
                        Label(
                            "If an account exists for \(email), you'll receive an email with instructions to reset your password.",
                            systemImage: "envelope.badge"
                        )
                    }
                } else {
                    Section {
                        TextField("Email", text: $email)
                            .textContentType(.username)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } footer: {
                        Text("We'll send a link to reset your password.")
                    }
                    if let errorMessage {
                        Section { InlineErrorText(message: errorMessage) }
                    }
                }
            }
            .navigationTitle("Reset Password")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(didSend ? "Done" : "Cancel") { dismiss() }
                }
                if !didSend {
                    ToolbarItem(placement: .confirmationAction) {
                        if isSending {
                            ProgressView()
                        } else {
                            Button("Send", action: send)
                                .disabled(email.isEmpty)
                        }
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func send() {
        isSending = true
        errorMessage = nil
        Task {
            defer { isSending = false }
            do {
                try await dependencies.auth.sendPasswordReset(to: email)
                didSend = true
            } catch {
                errorMessage = error.userMessage
            }
        }
    }
}

#Preview {
    PasswordResetView()
}
