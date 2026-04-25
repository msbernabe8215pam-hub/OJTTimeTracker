import Foundation

struct Attendance: Identifiable {
    let id: String
    let userId: String
    let date: String
    let timeIn: String?
    let timeOut: String?
    let totalHours: String
    let remainingHours: String?
}
