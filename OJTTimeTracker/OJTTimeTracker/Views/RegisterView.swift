import SwiftUI

struct RegisterView: View {
    @EnvironmentObject var authService: AuthService
    @Environment(\.dismiss) private var dismiss
    
    @State private var fullName = ""
    @State private var username = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var petName = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        Form {
            Section("Personal Information") {
                TextField("Full Name", text: $fullName)
                TextField("Username", text: $username)
                    .autocapitalization(.none)
                TextField("Email", text: $email)
                    .autocapitalization(.none)
                    .keyboardType(.emailAddress)
            }
            
            Section("Password") {
                SecureField("Password (min. 4 characters)", text: $password)
                SecureField("Confirm Password", text: $confirmPassword)
            }
            
            Section("Security Question") {
                Text("What was your first pet's name?")
                    .font(.caption)
                    .foregroundColor(.orange)
                TextField("Your answer", text: $petName)
                    .autocapitalization(.none)
            }
            
            Button(action: register) {
                Text("REGISTER")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
        }
        .navigationTitle("Create Account")
        .alert("Message", isPresented: $showingAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }
    
    private func register() {
        guard !fullName.isEmpty, !username.isEmpty, !email.isEmpty else {
            alertMessage = "Please fill all fields"
            showingAlert = true
            return
        }
        
        guard password.count >= 4 else {
            alertMessage = "Password must be at least 4 characters"
            showingAlert = true
            return
        }
        
        guard password == confirmPassword else {
            alertMessage = "Passwords do not match"
            showingAlert = true
            return
        }
        
        guard !petName.isEmpty else {
            alertMessage = "Security answer required"
            showingAlert = true
            return
        }
        
        if authService.doesUsernameExist(username: username) {
            alertMessage = "Username already exists"
            showingAlert = true
            return
        }
        
        if authService.doesEmailExist(email: email) {
            alertMessage = "Email already registered"
            showingAlert = true
            return
        }
        
        let success = authService.signUp(email: email, password: password, username: username, fullName: fullName, securityAnswer: petName)
        
        if success {
            dismiss()
        } else {
            alertMessage = "Registration failed"
            showingAlert = true
        }
    }
}
