import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var dbService: DatabaseService
    
    @State private var username = ""
    @State private var fullName = ""
    @State private var email = ""
    @State private var showingLogoutAlert = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("User Profile") {
                    HStack {
                        Text("Full Name:")
                        Spacer()
                        Text(fullName)
                            .foregroundColor(.gray)
                    }
                    
                    HStack {
                        Text("Username:")
                        Spacer()
                        Text(username)
                            .foregroundColor(.gray)
                    }
                    
                    HStack {
                        Text("Email:")
                        Spacer()
                        Text(email)
                            .foregroundColor(.gray)
                    }
                }
                
                Section("Account") {
                    Button("LOGOUT") {
                        showingLogoutAlert = true
                    }
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                
                Section("App Information") {
                    HStack {
                        Text("App Name:")
                        Spacer()
                        Text("OJT Time Tracker")
                            .foregroundColor(.gray)
                    }
                    
                    HStack {
                        Text("Version:")
                        Spacer()
                        Text("1.0")
                            .foregroundColor(.gray)
                    }
                    
                    HStack {
                        Text("© 2024 OJT Students")
                        Spacer()
                    }
                    .foregroundColor(.gray)
                }
            }
            .navigationTitle("Settings")
            .onAppear {
                loadProfile()
            }
            .alert("Logout", isPresented: $showingLogoutAlert) {
                Button("Yes") {
                    logout()
                }
                Button("No", role: .cancel) { }
            } message: {
                Text("Are you sure you want to logout?")
            }
        }
    }
    
    private func loadProfile() {
        username = authService.currentUser?.username ?? "N/A"
        fullName = authService.currentUser?.fullName ?? "N/A"
        email = authService.currentUser?.email ?? "N/A"
    }
    
    private func logout() {
        authService.signOut()
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            window.rootViewController = UIHostingController(rootView: ContentView())
            window.makeKeyAndVisible()
        }
    }
}
