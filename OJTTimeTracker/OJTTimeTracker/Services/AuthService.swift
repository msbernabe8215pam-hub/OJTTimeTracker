import Foundation
import SwiftUI

class AuthService: ObservableObject {
    @Published var currentUser: User?
    @Published var isLoggedIn = false
    
    private let db = DatabaseManager.shared
    
    init() {
        checkAuthState()
    }
    
    func checkAuthState() {
        if let userId = UserDefaults.standard.string(forKey: "currentUserId") {
            currentUser = db.getCurrentUser(userId: userId)
            isLoggedIn = currentUser != nil
        } else {
            isLoggedIn = false
        }
    }
    
    func signUp(email: String, password: String, username: String, fullName: String, securityAnswer: String) -> Bool {
        let success = db.registerUser(username: username, email: email, password: password, fullName: fullName, securityAnswer: securityAnswer)
        
        if success {
            return signIn(username: username, password: password)
        }
        return false
    }
    
    func signIn(username: String, password: String) -> Bool {
        if let user = db.loginUser(username: username, password: password) {
            currentUser = user
            isLoggedIn = true
            UserDefaults.standard.set(user.id, forKey: "currentUserId")
            return true
        }
        return false
    }
    
    func signOut() {
        currentUser = nil
        isLoggedIn = false
        UserDefaults.standard.removeObject(forKey: "currentUserId")
    }
    
    func doesUsernameExist(username: String) -> Bool {
        return db.doesUsernameExist(username: username)
    }
    
    func doesEmailExist(email: String) -> Bool {
        return db.isEmailExists(email: email)
    }
    
    func getSecurityQuestion(username: String) -> String {
        return db.getSecurityQuestion(username: username)
    }
    
    func verifySecurityAnswer(username: String, answer: String) -> Bool {
        return db.verifySecurityAnswer(username: username, answer: answer)
    }
    
    func resetPassword(username: String, newPassword: String) -> Bool {
        return db.resetPassword(username: username, newPassword: newPassword)
    }
}
