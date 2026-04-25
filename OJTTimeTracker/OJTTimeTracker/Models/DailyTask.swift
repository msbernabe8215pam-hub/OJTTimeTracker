import Foundation

struct DailyTask: Identifiable {
    let id: String
    let userId: String
    let attendanceId: String?
    let date: String
    let taskDescription: String
    let taskHours: String
    let isSaved: Bool
}
