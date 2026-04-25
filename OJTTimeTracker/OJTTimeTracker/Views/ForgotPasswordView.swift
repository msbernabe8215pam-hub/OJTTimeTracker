import SwiftUI

struct ForgotPasswordView: View {
    @EnvironmentObject var authService: AuthService
    @Environment(\.dismiss) private var dismiss
    
    @State private var username = ""
    @State private var securityAnswer = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var step = 1
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var securityQuestion = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Forgot Password")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            if step == 1 {
                // Step 1: Enter username
                VStack(spacing: 15) {
                    Text("Enter your username to verify your account")
                        .multilineTextAlignment(.center)
                        .foregroundColor(.gray)
                    
                    TextField("Username", text: $username)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .autocapitalization(.none)
                    
                    Button("Continue") {
                        checkUsername()
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
            } else if step == 2 {
                // Step 2: Security question
                VStack(spacing: 15) {
                    Text(securityQuestion)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                    
                    TextField("Your answer", text: $securityAnswer)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .autocapitalization(.none)
                    
                    Button("Verify") {
                        verifyAnswer()
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
            } else if step == 3 {
                // Step 3: Reset password
                VStack(spacing: 15) {
                    SecureField("New Password (min. 4 characters)", text: $newPassword)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    
                    SecureField("Confirm Password", text: $confirmPassword)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    
                    Button("Reset Password") {
                        resetPassword()
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
            }
            
            Button("Back to Login") {
                dismiss()
            }
            .padding(.top)
        }
        .padding()
        .alert("Message", isPresented: $showingAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }
    
    private func checkUsername() {
        guard !username.isEmpty else {
            alertMessage = "Please enter your username"
            showingAlert = true
            return
        }
        
        if authService.doesUsernameExist(username: username) {
            securityQuestion = authService.getSecurityQuestion(username: username)
            step = 2
        } else {
            alertMessage = "Username not found"
            showingAlert = true
        }
    }
    
    private func verifyAnswer() {
        guard !securityAnswer.isEmpty else {
            alertMessage = "Please enter your answer"
            showingAlert = true
            return
        }
        
        if authService.verifySecurityAnswer(username: username, answer: securityAnswer) {
            step = 3
        } else {
            alertMessage = "Incorrect answer"
            showingAlert = true
        }
    }
    
    private func resetPassword() {
        guard newPassword.count >= 4 else {
            alertMessage = "Password must be at least 4 characters"
            showingAlert = true
            return
        }
        
        guard newPassword == confirmPassword else {
            alertMessage = "Passwords do not match"
            showingAlert = true
            return
        }
        
        if authService.resetPassword(username: username, newPassword: newPassword) {
            alertMessage = "Password reset successful! Please login."
            showingAlert = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                dismiss()
            }
        } else {
            alertMessage = "Failed to reset password"
            showingAlert = true
        }
    }
}
