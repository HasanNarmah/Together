import SwiftUI

struct AuthFlowView: View {
    enum Screen {
        case signIn
        case register
    }

    @State private var screen: Screen = .signIn

    var body: some View {
        NavigationStack {
            Group {
                switch screen {
                case .signIn:
                    SignInView(onRegisterTapped: { screen = .register })
                case .register:
                    RegisterView(onSignInTapped: { screen = .signIn })
                }
            }
            .animation(.default, value: screen)
        }
    }
}

#Preview {
    AuthFlowView()
        .environment(SessionStore.preview(signedInAs: nil))
}
