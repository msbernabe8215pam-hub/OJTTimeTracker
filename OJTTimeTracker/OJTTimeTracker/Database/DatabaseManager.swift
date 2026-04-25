import Foundation
import SQLite3

class DatabaseManager {
    static let shared = DatabaseManager()
    private var db: OpaquePointer?
    
    private var dbPath: String {
        let documentDirectory = try! FileManager.default.url(for: .documentDirectory,
                                                              in: .userDomainMask,
                                                              appropriateFor: nil,
                                                              create: true)
        return documentDirectory.appendingPathComponent("OJTTimeTracker.sqlite").path
    }
    
    private init() {
        setupDatabase()
    }
    
    private func setupDatabase() {
        if sqlite3_open(dbPath, &db) != SQLITE_OK {
            print("Error opening database")
            return
        }
        createTables()
        print("Database created at: \(dbPath)")
    }
    
    private func createTables() {
        let createUsersTable = """
            CREATE TABLE IF NOT EXISTS users (
                id TEXT PRIMARY KEY,
                username TEXT UNIQUE,
                full_name TEXT,
                email TEXT UNIQUE,
                password TEXT,
                security_answer TEXT,
                total_target_hours TEXT DEFAULT '500:00:00',
                total_completed_hours TEXT DEFAULT '00:00:00',
                remaining_total_hours TEXT DEFAULT '500:00:00'
            )
        """
        
        let createAttendanceTable = """
            CREATE TABLE IF NOT EXISTS attendance (
                id TEXT PRIMARY KEY,
                user_id TEXT,
                date TEXT,
                time_in TEXT,
                time_out TEXT,
                total_hours TEXT DEFAULT '00:00:00',
                remaining_hours TEXT,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
            )
        """
        
        let createTasksTable = """
            CREATE TABLE IF NOT EXISTS tasks (
                id TEXT PRIMARY KEY,
                user_id TEXT,
                attendance_id TEXT,
                date TEXT,
                task_description TEXT,
                task_hours TEXT DEFAULT '00:00:00',
                is_saved INTEGER DEFAULT 0,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
                FOREIGN KEY (attendance_id) REFERENCES attendance(id) ON DELETE CASCADE
            )
        """
        
        executeQuery(createUsersTable)
        executeQuery(createAttendanceTable)
        executeQuery(createTasksTable)
    }
    
    private func executeQuery(_ query: String) {
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_step(statement)
            sqlite3_finalize(statement)
        }
    }
    
    // MARK: - User Methods
    func registerUser(username: String, email: String, password: String, fullName: String, securityAnswer: String) -> Bool {
        let id = UUID().uuidString
        let query = "INSERT INTO users (id, username, full_name, email, password, security_answer) VALUES (?, ?, ?, ?, ?, ?)"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (id as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 2, (username as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 3, (fullName as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 4, (email as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 5, (password as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 6, (securityAnswer.lowercased() as NSString).utf8String, -1, nil)
            
            if sqlite3_step(statement) == SQLITE_DONE {
                sqlite3_finalize(statement)
                return true
            }
        }
        sqlite3_finalize(statement)
        return false
    }
    
    func loginUser(username: String, password: String) -> User? {
        let query = "SELECT * FROM users WHERE username = ? AND password = ?"
        var statement: OpaquePointer?
        var user: User?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (username as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 2, (password as NSString).utf8String, -1, nil)
            
            if sqlite3_step(statement) == SQLITE_ROW {
                let id = String(cString: sqlite3_column_text(statement, 0))
                let username = String(cString: sqlite3_column_text(statement, 1))
                let fullName = String(cString: sqlite3_column_text(statement, 2))
                let email = String(cString: sqlite3_column_text(statement, 3))
                let securityAnswer = String(cString: sqlite3_column_text(statement, 5))
                let totalTargetHours = String(cString: sqlite3_column_text(statement, 6))
                let totalCompletedHours = String(cString: sqlite3_column_text(statement, 7))
                let remainingTotalHours = String(cString: sqlite3_column_text(statement, 8))
                
                user = User(
                    id: id,
                    username: username,
                    fullName: fullName,
                    email: email,
                    securityAnswer: securityAnswer,
                    totalTargetHours: totalTargetHours,
                    totalCompletedHours: totalCompletedHours,
                    remainingTotalHours: remainingTotalHours
                )
            }
        }
        sqlite3_finalize(statement)
        return user
    }
    
    func isUsernameExists(username: String) -> Bool {
        let query = "SELECT 1 FROM users WHERE username = ?"
        var statement: OpaquePointer?
        var exists = false
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (username as NSString).utf8String, -1, nil)
            if sqlite3_step(statement) == SQLITE_ROW {
                exists = true
            }
        }
        sqlite3_finalize(statement)
        return exists
    }
    
    func isEmailExists(email: String) -> Bool {
        let query = "SELECT 1 FROM users WHERE email = ?"
        var statement: OpaquePointer?
        var exists = false
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (email as NSString).utf8String, -1, nil)
            if sqlite3_step(statement) == SQLITE_ROW {
                exists = true
            }
        }
        sqlite3_finalize(statement)
        return exists
    }
    
    func doesUsernameExist(username: String) -> Bool {
        return isUsernameExists(username: username)
    }
    
    func getSecurityQuestion(username: String) -> String {
        return "What was your first pet's name?"
    }
    
    func verifySecurityAnswer(username: String, answer: String) -> Bool {
        let query = "SELECT security_answer FROM users WHERE username = ?"
        var statement: OpaquePointer?
        var verified = false
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (username as NSString).utf8String, -1, nil)
            if sqlite3_step(statement) == SQLITE_ROW {
                let storedAnswer = String(cString: sqlite3_column_text(statement, 0))
                verified = storedAnswer.lowercased() == answer.lowercased()
            }
        }
        sqlite3_finalize(statement)
        return verified
    }
    
    func resetPassword(username: String, newPassword: String) -> Bool {
        let query = "UPDATE users SET password = ? WHERE username = ?"
        var statement: OpaquePointer?
        var success = false
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (newPassword as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 2, (username as NSString).utf8String, -1, nil)
            if sqlite3_step(statement) == SQLITE_DONE {
                success = true
            }
        }
        sqlite3_finalize(statement)
        return success
    }
    
    func getCurrentUser(userId: String) -> User? {
        let query = "SELECT * FROM users WHERE id = ?"
        var statement: OpaquePointer?
        var user: User?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (userId as NSString).utf8String, -1, nil)
            if sqlite3_step(statement) == SQLITE_ROW {
                let id = String(cString: sqlite3_column_text(statement, 0))
                let username = String(cString: sqlite3_column_text(statement, 1))
                let fullName = String(cString: sqlite3_column_text(statement, 2))
                let email = String(cString: sqlite3_column_text(statement, 3))
                let securityAnswer = String(cString: sqlite3_column_text(statement, 5))
                let totalTargetHours = String(cString: sqlite3_column_text(statement, 6))
                let totalCompletedHours = String(cString: sqlite3_column_text(statement, 7))
                let remainingTotalHours = String(cString: sqlite3_column_text(statement, 8))
                
                user = User(
                    id: id,
                    username: username,
                    fullName: fullName,
                    email: email,
                    securityAnswer: securityAnswer,
                    totalTargetHours: totalTargetHours,
                    totalCompletedHours: totalCompletedHours,
                    remainingTotalHours: remainingTotalHours
                )
            }
        }
        sqlite3_finalize(statement)
        return user
    }
    
    func getTargetTotalHours(userId: String) -> String {
        let query = "SELECT total_target_hours FROM users WHERE id = ?"
        var statement: OpaquePointer?
        var targetTotal = "500:00:00"
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (userId as NSString).utf8String, -1, nil)
            if sqlite3_step(statement) == SQLITE_ROW {
                targetTotal = String(cString: sqlite3_column_text(statement, 0))
            }
        }
        sqlite3_finalize(statement)
        return targetTotal
    }
    
    func updateTotalCompletedHours(userId: String, newTotal: String) {
        let targetTotal = getTargetTotalHours(userId: userId)
        let newRemaining = calculateRemaining(target: targetTotal, completed: newTotal)
        
        let query = "UPDATE users SET total_completed_hours = ?, remaining_total_hours = ? WHERE id = ?"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (newTotal as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 2, (newRemaining as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 3, (userId as NSString).utf8String, -1, nil)
            sqlite3_step(statement)
            print("DEBUG: Updated total completed: \(newTotal), new remaining: \(newRemaining)")
        }
        sqlite3_finalize(statement)
    }
    
    func updateRemainingTotalHours(userId: String, newRemaining: String) {
        let query = "UPDATE users SET remaining_total_hours = ? WHERE id = ?"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (newRemaining as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 2, (userId as NSString).utf8String, -1, nil)
            sqlite3_step(statement)
        }
        sqlite3_finalize(statement)
    }
    
    func updateTargetTotalHours(userId: String, newTarget: String) {
        let query = "UPDATE users SET total_target_hours = ? WHERE id = ?"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (newTarget as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 2, (userId as NSString).utf8String, -1, nil)
            sqlite3_step(statement)
        }
        sqlite3_finalize(statement)
    }
    
    private func calculateRemaining(target: String, completed: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        
        guard let t = formatter.date(from: target),
              let c = formatter.date(from: completed) else {
            return target
        }
        
        var diff = t.timeIntervalSinceReferenceDate - c.timeIntervalSinceReferenceDate
        if diff < 0 { diff = 0 }
        
        let hours = Int(diff) / 3600
        let minutes = (Int(diff) % 3600) / 60
        let seconds = Int(diff) % 60
        
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
    
    // MARK: - Attendance Methods (unchanged)
    func getAttendance(userId: String) -> [Attendance] {
        var attendanceList: [Attendance] = []
        let query = "SELECT * FROM attendance WHERE user_id = ? ORDER BY date DESC"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (userId as NSString).utf8String, -1, nil)
            
            while sqlite3_step(statement) == SQLITE_ROW {
                let id = String(cString: sqlite3_column_text(statement, 0))
                let userId = String(cString: sqlite3_column_text(statement, 1))
                let date = String(cString: sqlite3_column_text(statement, 2))
                let timeIn = sqlite3_column_text(statement, 3).map { String(cString: $0) }
                let timeOut = sqlite3_column_text(statement, 4).map { String(cString: $0) }
                let totalHours = String(cString: sqlite3_column_text(statement, 5))
                let remainingHours = sqlite3_column_text(statement, 6).map { String(cString: $0) }
                
                let attendance = Attendance(
                    id: id,
                    userId: userId,
                    date: date,
                    timeIn: timeIn,
                    timeOut: timeOut,
                    totalHours: totalHours,
                    remainingHours: remainingHours
                )
                attendanceList.append(attendance)
            }
        }
        sqlite3_finalize(statement)
        return attendanceList
    }
    
    func getAttendanceByDate(userId: String, date: String) -> Attendance? {
        let query = "SELECT * FROM attendance WHERE user_id = ? AND date = ?"
        var statement: OpaquePointer?
        var attendance: Attendance?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (userId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 2, (date as NSString).utf8String, -1, nil)
            
            if sqlite3_step(statement) == SQLITE_ROW {
                let id = String(cString: sqlite3_column_text(statement, 0))
                let userId = String(cString: sqlite3_column_text(statement, 1))
                let date = String(cString: sqlite3_column_text(statement, 2))
                let timeIn = sqlite3_column_text(statement, 3).map { String(cString: $0) }
                let timeOut = sqlite3_column_text(statement, 4).map { String(cString: $0) }
                let totalHours = String(cString: sqlite3_column_text(statement, 5))
                let remainingHours = sqlite3_column_text(statement, 6).map { String(cString: $0) }
                
                attendance = Attendance(
                    id: id,
                    userId: userId,
                    date: date,
                    timeIn: timeIn,
                    timeOut: timeOut,
                    totalHours: totalHours,
                    remainingHours: remainingHours
                )
            }
        }
        sqlite3_finalize(statement)
        return attendance
    }
    
    func insertAttendance(userId: String, date: String, timeIn: String, timeOut: String, totalHours: String, remainingHours: String) {
        let id = UUID().uuidString
        let query = "INSERT INTO attendance (id, user_id, date, time_in, time_out, total_hours, remaining_hours) VALUES (?, ?, ?, ?, ?, ?, ?)"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (id as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 2, (userId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 3, (date as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 4, (timeIn as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 5, (timeOut as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 6, (totalHours as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 7, (remainingHours as NSString).utf8String, -1, nil)
            sqlite3_step(statement)
        }
        sqlite3_finalize(statement)
    }
    
    func updateAttendance(id: String, userId: String, timeIn: String, timeOut: String, totalHours: String, remainingHours: String) {
        let query = "UPDATE attendance SET time_in = ?, time_out = ?, total_hours = ?, remaining_hours = ? WHERE id = ? AND user_id = ?"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (timeIn as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 2, (timeOut as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 3, (totalHours as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 4, (remainingHours as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 5, (id as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 6, (userId as NSString).utf8String, -1, nil)
            sqlite3_step(statement)
        }
        sqlite3_finalize(statement)
    }
    
    func deleteAttendance(id: String) {
        let query = "DELETE FROM attendance WHERE id = ?"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (id as NSString).utf8String, -1, nil)
            sqlite3_step(statement)
        }
        sqlite3_finalize(statement)
    }
    
    // MARK: - Task Methods
    func getDraftTasks(attendanceId: String) -> [DailyTask] {
        var taskList: [DailyTask] = []
        let query = "SELECT * FROM tasks WHERE attendance_id = ? AND is_saved = 0"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (attendanceId as NSString).utf8String, -1, nil)
            
            while sqlite3_step(statement) == SQLITE_ROW {
                let id = String(cString: sqlite3_column_text(statement, 0))
                let userId = String(cString: sqlite3_column_text(statement, 1))
                let attendanceId = String(cString: sqlite3_column_text(statement, 2))
                let date = String(cString: sqlite3_column_text(statement, 3))
                let taskDescription = String(cString: sqlite3_column_text(statement, 4))
                let taskHours = String(cString: sqlite3_column_text(statement, 5))
                let isSaved = sqlite3_column_int(statement, 6) == 1
                
                let task = DailyTask(
                    id: id,
                    userId: userId,
                    attendanceId: attendanceId,
                    date: date,
                    taskDescription: taskDescription,
                    taskHours: taskHours,
                    isSaved: isSaved
                )
                taskList.append(task)
            }
        }
        sqlite3_finalize(statement)
        return taskList
    }
    
    func insertDraftTask(userId: String, attendanceId: String, date: String, description: String, hours: String) {
        let id = UUID().uuidString
        let query = "INSERT INTO tasks (id, user_id, attendance_id, date, task_description, task_hours, is_saved) VALUES (?, ?, ?, ?, ?, ?, 0)"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (id as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 2, (userId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 3, (attendanceId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 4, (date as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 5, (description as NSString).utf8String, -1, nil)
            sqlite3_bind_text(statement, 6, (hours as NSString).utf8String, -1, nil)
            sqlite3_step(statement)
        }
        sqlite3_finalize(statement)
    }
    
    func deleteDraftTask(id: String) {
        let query = "DELETE FROM tasks WHERE id = ?"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (id as NSString).utf8String, -1, nil)
            sqlite3_step(statement)
        }
        sqlite3_finalize(statement)
    }
    
    func saveTasksToReport(attendanceId: String) {
        let query = "UPDATE tasks SET is_saved = 1 WHERE attendance_id = ? AND is_saved = 0"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (attendanceId as NSString).utf8String, -1, nil)
            sqlite3_step(statement)
        }
        sqlite3_finalize(statement)
    }
    
    func getSavedReports(userId: String) -> [Attendance] {
        var reports: [Attendance] = []
        let query = """
            SELECT DISTINCT a.* FROM attendance a
            INNER JOIN tasks t ON a.id = t.attendance_id
            WHERE a.user_id = ? AND t.is_saved = 1
            ORDER BY a.date DESC
        """
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (userId as NSString).utf8String, -1, nil)
            
            while sqlite3_step(statement) == SQLITE_ROW {
                let id = String(cString: sqlite3_column_text(statement, 0))
                let userId = String(cString: sqlite3_column_text(statement, 1))
                let date = String(cString: sqlite3_column_text(statement, 2))
                let timeIn = sqlite3_column_text(statement, 3).map { String(cString: $0) }
                let timeOut = sqlite3_column_text(statement, 4).map { String(cString: $0) }
                let totalHours = String(cString: sqlite3_column_text(statement, 5))
                let remainingHours = sqlite3_column_text(statement, 6).map { String(cString: $0) }
                
                let report = Attendance(
                    id: id,
                    userId: userId,
                    date: date,
                    timeIn: timeIn,
                    timeOut: timeOut,
                    totalHours: totalHours,
                    remainingHours: remainingHours
                )
                reports.append(report)
            }
        }
        sqlite3_finalize(statement)
        return reports
    }
    
    func getSavedTasks(reportId: String) -> [DailyTask] {
        var taskList: [DailyTask] = []
        let query = "SELECT * FROM tasks WHERE attendance_id = ? AND is_saved = 1"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, (reportId as NSString).utf8String, -1, nil)
            
            while sqlite3_step(statement) == SQLITE_ROW {
                let id = String(cString: sqlite3_column_text(statement, 0))
                let userId = String(cString: sqlite3_column_text(statement, 1))
                let attendanceId = String(cString: sqlite3_column_text(statement, 2))
                let date = String(cString: sqlite3_column_text(statement, 3))
                let taskDescription = String(cString: sqlite3_column_text(statement, 4))
                let taskHours = String(cString: sqlite3_column_text(statement, 5))
                let isSaved = sqlite3_column_int(statement, 6) == 1
                
                let task = DailyTask(
                    id: id,
                    userId: userId,
                    attendanceId: attendanceId,
                    date: date,
                    taskDescription: taskDescription,
                    taskHours: taskHours,
                    isSaved: isSaved
                )
                taskList.append(task)
            }
        }
        sqlite3_finalize(statement)
        return taskList
    }
}
