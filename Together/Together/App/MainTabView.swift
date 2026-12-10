import SwiftUI

enum AppTab: Hashable {
    case events
    case search
    case nearby
    case profile
}

struct MainTabView: View {
    let currentUserID: User.ID
    @State private var selection: AppTab = .events

    var body: some View {
        TabView(selection: $selection) {
            Tab("Events", systemImage: "rectangle.stack.fill", value: AppTab.events) {
                FeedView(currentUserID: currentUserID)
            }
            Tab("Search", systemImage: "magnifyingglass", value: AppTab.search) {
                SearchView(currentUserID: currentUserID)
            }
            Tab("Nearby", systemImage: "location.fill", value: AppTab.nearby) {
                NearbyView(currentUserID: currentUserID)
            }
            Tab("Profile", systemImage: "person.crop.circle.fill", value: AppTab.profile) {
                ProfileView()
            }
        }
    }
}

#Preview {
    MainTabView(currentUserID: SampleData.previewUser.id)
        .environment(SessionStore.preview())
}
