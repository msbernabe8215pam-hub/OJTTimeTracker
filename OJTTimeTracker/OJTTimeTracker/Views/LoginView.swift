import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authService: AuthService
    @State private var username = ""
    @State private var password = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var showingForgotPassword = false
    @State private var showingRegister = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "clock.fill")
                    .resizable()
                    .frame(width: 100, height: 100)
                    .foregroundColor(.blue)
                    .padding(.bottom, 20)
                
                Text("OJT Time Tracker")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
                
                VStack(spacing: 15) {
                    TextField("Username", text: $username)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .autocapitalization(.none)
                    
                    SecureField("Password", text: $password)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                .padding(.horizontal)
                
                Button(action: login) {
                    Text("LOGIN")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
                .padding(.horizontal)
                
                Button("Forgot Password?") {
                    showingForgotPassword = true
                }
                .font(.caption)
                
                Button("Don't have an account? Register") {
                    showingRegister = true
                }
                .padding(.top)
            }
            .padding()
            .navigationDestination(isPresented: $showingForgotPassword) {
                ForgotPasswordView()
                    .environmentObject(authService)
            }
            .navigationDestination(isPresented: $showingRegister) {
                RegisterView()
                    .environmentObject(authService)
            }
            .alert("Message", isPresented: $showingAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    private func login() {
        guard !username.isEmpty, !password.isEmpty else {
            alertMessage = "Please fill all fields"
            showingAlert = true
            return
        }
        
        if authService.signIn(username: username, password: password) {
            // Login successful
        } else {
            alertMessage = "Invalid username or password"
            showingAlert = true
        }
    }
}
