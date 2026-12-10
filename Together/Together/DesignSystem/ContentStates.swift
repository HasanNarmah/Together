import SwiftUI

enum LoadPhase: Equatable {
    case idle
    case loading
    case loaded
    case failed(String)
}

/// Shows a spinner, error with retry, or the content depending on `phase`.
struct PhaseView<Content: View>: View {
    let phase: LoadPhase
    let retry: @MainActor () async -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        switch phase {
        case .idle, .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn't load", systemImage: "wifi.exclamationmark")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") {
                    Task { await retry() }
                }
                .buttonStyle(.bordered)
            }
        case .loaded:
            content()
        }
    }
}
