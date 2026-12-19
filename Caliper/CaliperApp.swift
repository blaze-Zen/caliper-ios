import SwiftUI

@main
struct CaliperApp: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)       // orange & black identity
                .tint(.calAccent)
                .task { await Notifications.requestAuth() }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var store: Store
    @AppStorage("didOnboard") private var didOnboard = false
    @State private var tab = 0
    var body: some View {
        TabView(selection: $tab) {
            TodayView().tabItem { Label("Food", systemImage: "fork.knife") }.tag(0)
            TrainView().tabItem { Label("Train", systemImage: "dumbbell.fill") }.tag(1)
            TrendsView().tabItem { Label("Trends", systemImage: "chart.line.uptrend.xyaxis") }.tag(2)
            PlanView().tabItem { Label("Plan", systemImage: "target") }.tag(3)
            YouView().tabItem { Label("You", systemImage: "person.fill") }.tag(4)
        }
        .tabBarStyled()
        .fullScreenCover(isPresented: Binding(
            get: { !didOnboard && store.isFreshInstall },
            set: { if !$0 { didOnboard = true } })) {
            OnboardingView { didOnboard = true }.environmentObject(store)
        }
    }
}

// Keep the tab bar readable on the dark theme.
private extension View {
    func tabBarStyled() -> some View {
        self.onAppear {
            let a = UITabBarAppearance(); a.configureWithOpaqueBackground()
            a.backgroundColor = UIColor(Color.calSurface)
            UITabBar.appearance().standardAppearance = a
            UITabBar.appearance().scrollEdgeAppearance = a
        }
    }
}
