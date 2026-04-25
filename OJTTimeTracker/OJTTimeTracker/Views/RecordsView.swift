import SwiftUI

struct RecordsView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var dbService: DatabaseService
    
    @State private var attendanceList: [Attendance] = []
    @State private var totalRemaining = "00:00:00"
    @State private var selectedAttendance: Attendance?
    @State private var showingEditSheet = false
    
    var body: some View {
        NavigationStack {
            VStack {
                Text("Daily Attendance Records")
                    .font(.title2)
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue.opacity(0.2))
                
                Text("Total Remaining: \(totalRemaining)")
                    .font(.headline)
                    .foregroundColor(.red)
                    .padding()
                
                if attendanceList.isEmpty {
                    Text("No attendance records yet")
                        .foregroundColor(.gray)
                        .padding()
                } else {
                    List(attendanceList) { attendance in
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Date: \(attendance.date)")
                                .font(.headline)
                            Text("Time In: \(attendance.timeIn ?? "--:--:--")")
                            Text("Time Out: \(attendance.timeOut ?? "--:--:--")")
                            Text("Hours: \(attendance.totalHours)")
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                            Text("Remaining: \(attendance.remainingHours ?? "Not set")")
                                .fontWeight(.bold)
                                .foregroundColor(.red)
                            
                            HStack {
                                Button("Edit") {
                                    selectedAttendance = attendance
                                    showingEditSheet = true
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.blue)
                                
                                Button("Delete") {
                                    deleteAttendance(attendance)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.red)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Records")
            .onAppear {
                loadData()
            }
            .refreshable {
                loadData()
            }
            .sheet(isPresented: $showingEditSheet) {
                if let attendance = selectedAttendance {
                    EditAttendanceView(attendance: attendance, onRefresh: {
                        loadData()
                    })
                    .environmentObject(authService)
                    .environmentObject(dbService)
                }
            }
        }
    }
    
    private func loadData() {
        guard let userId = authService.currentUser?.id else { return }
        attendanceList = dbService.getAttendance(userId: userId)
        totalRemaining = dbService.getRemainingTotalHours(userId: userId)
    }
    
    private func deleteAttendance(_ attendance: Attendance) {
        dbService.deleteAttendance(id: attendance.id)
        loadData()
    }
}

struct EditAttendanceView: View {
    let attendance: Attendance
    let onRefresh: () -> Void
    
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var dbService: DatabaseService
    @Environment(\.dismiss) private var dismiss
    
    @State private var timeIn = ""
    @State private var timeOut = ""
    @State private var tasks: [DailyTask] = []
    @State private var newTaskDesc = ""
    @State private var newTaskHours = ""
    @State private var newTaskMinutes = ""
    
    private let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Edit Time") {
                    Text("Date: \(attendance.date)")
                    TextField("Time In (HH:MM:SS)", text: $timeIn)
                    TextField("Time Out (HH:MM:SS)", text: $timeOut)
                }
                
                Section("Draft Tasks") {
                    if tasks.isEmpty {
                        Text("No draft tasks yet")
                            .foregroundColor(.gray)
                    } else {
                        ForEach(tasks) { task in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(task.taskDescription)
                                        .fontWeight(.bold)
                                    Text("Hours: \(task.taskHours)")
                                        .font(.caption)
                                }
                                Spacer()
                                Button("Delete") {
                                    deleteTask(task)
                                }
                                .foregroundColor(.red)
                            }
                        }
                    }
                    
                    VStack(alignment: .leading) {
                        Text("Add New Task")
                            .font(.headline)
                            .padding(.top)
                        TextField("Task description", text: $newTaskDesc)
                        HStack {
                            TextField("Hours", text: $newTaskHours)
                                .keyboardType(.numberPad)
                            Text(":")
                            TextField("Minutes", text: $newTaskMinutes)
                                .keyboardType(.numberPad)
                        }
                        Button("Add Task") {
                            addTask()
                        }
                        .disabled(newTaskDesc.isEmpty)
                    }
                }
                
                Section {
                    Button("Save to Daily Report") {
                        saveToReport()
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundColor(.green)
                }
            }
            .navigationTitle("Edit Attendance")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                    }
                }
            }
        }
        .onAppear {
            loadTasks()
            timeIn = attendance.timeIn ?? ""
            timeOut = attendance.timeOut ?? ""
        }
    }
    
    private func loadTasks() {
        tasks = dbService.getDraftTasks(attendanceId: attendance.id)
    }
    
    private func addTask() {
        guard let userId = authService.currentUser?.id else { return }
        
        let hours = Int(newTaskHours) ?? 0
        let minutes = Int(newTaskMinutes) ?? 0
        let hoursSpent = String(format: "%02d:%02d:00", hours, minutes)
        
        dbService.insertDraftTask(userId: userId, attendanceId: attendance.id, date: attendance.date, description: newTaskDesc, hours: hoursSpent)
        
        loadTasks()
        newTaskDesc = ""
        newTaskHours = ""
        newTaskMinutes = ""
    }
    
    private func deleteTask(_ task: DailyTask) {
        dbService.deleteDraftTask(id: task.id)
        loadTasks()
    }
    
    private func saveToReport() {
        dbService.saveTasksToReport(attendanceId: attendance.id)
        onRefresh()
        dismiss()
    }
    
    private func saveChanges() {
        guard let userId = authService.currentUser?.id else { return }
        
        guard let timeInDate = timeFormatter.date(from: timeIn),
              let timeOutDate = timeFormatter.date(from: timeOut) else { return }
        
        let diff = timeOutDate.timeIntervalSince(timeInDate)
        let hours = Int(diff) / 3600
        let minutes = (Int(diff) % 3600) / 60
        let seconds = Int(diff) % 60
        let newTotal = String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        
        dbService.updateAttendance(id: attendance.id, userId: userId, timeIn: timeIn, timeOut: timeOut, totalHours: newTotal, remainingHours: attendance.remainingHours ?? "")
        
        onRefresh()
        dismiss()
    }
}
