import SwiftUI

@main
struct TogetherApp: App {
    @State private var session: SessionStore
    private let dependencies: AppDependencies

    init() {
        let dependencies = AppDependencies.live()
        self.dependencies = dependencies
        _session = State(initialValue: SessionStore(auth: dependencies.auth))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session)
                .environment(\.dependencies, dependencies)
        }
    }
}
