import Foundation

class DatabaseService: ObservableObject {
    private let db = DatabaseManager.shared
    
    // MARK: - User Profile
    func updateProfile(userId: String, totalTargetHours: String) {
        db.updateTargetTotalHours(userId: userId, newTarget: totalTargetHours)
    }
    
    func getProfile(userId: String) -> User? {
        return db.getCurrentUser(userId: userId)
    }
    
    // MARK: - Attendance
    func getAttendance(userId: String) -> [Attendance] {
        return db.getAttendance(userId: userId)
    }
    
    func getAttendanceByDate(userId: String, date: String) -> Attendance? {
        return db.getAttendanceByDate(userId: userId, date: date)
    }
    
    func insertAttendance(userId: String, date: String, timeIn: String, timeOut: String, totalHours: String, remainingHours: String) {
        db.insertAttendance(userId: userId, date: date, timeIn: timeIn, timeOut: timeOut, totalHours: totalHours, remainingHours: remainingHours)
    }
    
    func updateAttendance(id: String, userId: String, timeIn: String, timeOut: String, totalHours: String, remainingHours: String) {
        db.updateAttendance(id: id, userId: userId, timeIn: timeIn, timeOut: timeOut, totalHours: totalHours, remainingHours: remainingHours)
    }
    
    func deleteAttendance(id: String) {
        db.deleteAttendance(id: id)
    }
    
    // MARK: - Tasks
    func getDraftTasks(attendanceId: String) -> [DailyTask] {
        return db.getDraftTasks(attendanceId: attendanceId)
    }
    
    func insertDraftTask(userId: String, attendanceId: String, date: String, description: String, hours: String) {
        db.insertDraftTask(userId: userId, attendanceId: attendanceId, date: date, description: description, hours: hours)
    }
    
    func deleteDraftTask(id: String) {
        db.deleteDraftTask(id: id)
    }
    
    func saveTasksToReport(attendanceId: String) {
        db.saveTasksToReport(attendanceId: attendanceId)
    }
    
    func getSavedReports(userId: String) -> [Attendance] {
        return db.getSavedReports(userId: userId)
    }
    
    func getSavedTasks(reportId: String) -> [DailyTask] {
        return db.getSavedTasks(reportId: reportId)
    }
    
    // MARK: - Progress
    func updateTotalCompletedHours(userId: String, newTotal: String) {
        db.updateTotalCompletedHours(userId: userId, newTotal: newTotal)
    }
    
    func updateRemainingTotalHours(userId: String, newRemaining: String) {
        db.updateRemainingTotalHours(userId: userId, newRemaining: newRemaining)
    }
    
    func getTotalCompletedHours(userId: String) -> String {
        return db.getCurrentUser(userId: userId)?.totalCompletedHours ?? "00:00:00"
    }
    
    func getRemainingTotalHours(userId: String) -> String {
        return db.getCurrentUser(userId: userId)?.remainingTotalHours ?? "00:00:00"
    }
    
    func getTargetTotalHours(userId: String) -> String {
        return db.getCurrentUser(userId: userId)?.totalTargetHours ?? "00:00:00"
    }
}
