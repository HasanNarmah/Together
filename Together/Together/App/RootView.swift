import SwiftUI

struct RootView: View {
    @Environment(SessionStore.self) private var session

    var body: some View {
        Group {
            switch session.state {
            case .restoring:
                LaunchView()
            case .signedOut:
                AuthFlowView()
                    .transition(.opacity)
            case .signedIn(let user):
                MainTabView(currentUserID: user.id)
                    .id(user.id)
                    .transition(.opacity)
            }
        }
        .animation(.default, value: session.state)
        .task { await session.restore() }
    }
}

private struct LaunchView: View {
    var body: some View {
        BrandMark(style: .large)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemBackground))
    }
}

#Preview {
    RootView()
        .environment(SessionStore(auth: AppDependencies.preview.auth))
}
