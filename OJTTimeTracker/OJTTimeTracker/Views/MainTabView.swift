import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var authService: AuthService
    @StateObject private var dbService = DatabaseService()
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            TimeInOutView()
                .environmentObject(authService)
                .environmentObject(dbService)
                .tabItem {
                    Label("Time In/Out", systemImage: "clock.fill")
                }
                .tag(0)
            
            RecordsView()
                .environmentObject(authService)
                .environmentObject(dbService)
                .tabItem {
                    Label("Records", systemImage: "list.bullet")
                }
                .tag(1)
            
            ReportView()
                .environmentObject(authService)
                .environmentObject(dbService)
                .tabItem {
                    Label("Report", systemImage: "doc.text.fill")
                }
                .tag(2)
            
            SettingsView()
                .environmentObject(authService)
                .environmentObject(dbService)
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .tag(3)
        }
    }
}
