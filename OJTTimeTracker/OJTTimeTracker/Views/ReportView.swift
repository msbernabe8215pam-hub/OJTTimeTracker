import SwiftUI

struct ReportView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var dbService: DatabaseService
    
    @State private var reports: [Attendance] = []
    @State private var totalRemaining = "00:00:00"
    
    var body: some View {
        NavigationStack {
            VStack {
                Text("Daily Accomplishment Report")
                    .font(.title2)
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue.opacity(0.2))
                
                Text("Total Remaining Hours: \(totalRemaining)")
                    .font(.headline)
                    .foregroundColor(.red)
                    .padding()
                
                if reports.isEmpty {
                    Text("No saved reports yet.\n\nGo to Records tab, edit a day, add tasks, and click 'Save to Daily Report'.")
                        .multilineTextAlignment(.center)
                        .foregroundColor(.gray)
                        .padding()
                } else {
                    List(reports) { report in
                        ReportCardView(report: report)
                            .environmentObject(dbService)
                    }
                }
            }
            .navigationTitle("Daily Report")
            .onAppear {
                loadReports()
            }
            .refreshable {
                loadReports()
            }
        }
    }
    
    private func loadReports() {
        guard let userId = authService.currentUser?.id else { return }
        reports = dbService.getSavedReports(userId: userId)
        totalRemaining = dbService.getRemainingTotalHours(userId: userId)
    }
}

struct ReportCardView: View {
    let report: Attendance
    @EnvironmentObject var dbService: DatabaseService
    @State private var tasks: [DailyTask] = []
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(formatDate(report.date))
                .font(.headline)
                .foregroundColor(.blue)
            
            Divider()
            
            Text("Time In: \(report.timeIn ?? "--:--:--")")
            Text("Time Out: \(report.timeOut ?? "--:--:--")")
            Text("Hours Completed: \(report.totalHours)")
                .fontWeight(.bold)
                .foregroundColor(.green)
            Text("Remaining: \(report.remainingHours ?? "Not set")")
                .fontWeight(.bold)
                .foregroundColor(.red)
            
            Divider()
            
            Text("TASKS COMPLETED")
                .font(.subheadline)
                .fontWeight(.bold)
            
            if tasks.isEmpty {
                Text("No tasks for this day")
                    .foregroundColor(.gray)
            } else {
                ForEach(tasks) { task in
                    HStack {
                        Text("✓ \(task.taskDescription)")
                        Spacer()
                        Text(task.taskHours)
                            .foregroundColor(.blue)
                    }
                    .font(.caption)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .onAppear {
            loadTasks()
        }
    }
    
    private func loadTasks() {
        tasks = dbService.getSavedTasks(reportId: report.id)
    }
    
    private func formatDate(_ date: String) -> String {
        let inputFormatter = DateFormatter()
        inputFormatter.dateFormat = "yyyy-MM-dd"
        
        let outputFormatter = DateFormatter()
        outputFormatter.dateFormat = "MMMM dd, yyyy"
        
        if let dateObj = inputFormatter.date(from: date) {
            return outputFormatter.string(from: dateObj)
        }
        return date
    }
}
