import SwiftUI

/// The app's root: the chat with Sam, and a metrics dashboard heavy enough to show how a busy
/// screen behaves.
struct MainView: View {
    @State private var model = DashboardModel()

    var body: some View {
        TabView {
            ChatView()
                .tabItem { Label("Chats", systemImage: "bubble.left.and.bubble.right") }
            NavigationStack {
                DashboardScreen()
            }
            .tabItem { Label("Metrics", systemImage: "chart.xyaxis.line") }
        }
        .environment(model)
    }
}
