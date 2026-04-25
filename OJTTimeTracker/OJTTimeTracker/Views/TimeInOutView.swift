import SwiftUI

struct TimeInOutView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var dbService: DatabaseService
    
    @State private var currentDate = ""
    @State private var timeIn = "--:--:--"
    @State private var timeOut = "--:--:--"
    @State private var todayHours = "00:00:00"
    @State private var totalCompleted = "00:00:00"
    @State private var totalRemaining = "00:00:00"
    @State private var targetTotal = "500:00:00"
    @State private var isTimedIn = false
    @State private var isTimedOut = false
    @State private var showingTargetDialog = false
    @State private var showingLunchDialog = false
    @State private var newTargetHours = ""
    @State private var newTargetMinutes = ""
    @State private var deductLunch = false
    
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
    
    private let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text(currentDate)
                    .font(.title2)
                    .fontWeight(.bold)
                    .padding()
                
                VStack(spacing: 10) {
                    Text("OVERALL PROGRESS")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.blue)
                        .foregroundColor(.white)
                    
                    Text("Target Total: \(targetTotal)")
                        .font(.subheadline)
                    
                    Text("Total Completed: \(totalCompleted)")
                        .font(.subheadline)
                        .foregroundColor(.green)
                        .fontWeight(.bold)
                    
                    Text("Total Remaining: \(totalRemaining)")
                        .font(.subheadline)
                        .foregroundColor(.red)
                        .fontWeight(.bold)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                
                Button(action: { showingTargetDialog = true }) {
                    Text("Set TOTAL Target Hours")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
                
                Divider()
                
                VStack(spacing: 15) {
                    Text("Time In: \(timeIn)")
                        .font(.title2)
                    
                    Button(action: timeInAction) {
                        Text("TIME IN")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(isTimedIn ? Color.gray : Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                    .disabled(isTimedIn)
                    
                    Text("Time Out: \(timeOut)")
                        .font(.title2)
                    
                    Button(action: timeOutAction) {
                        Text("TIME OUT")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(isTimedOut ? Color.gray : Color.red)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                    .disabled(isTimedOut || !isTimedIn)
                    
                    Text("Today's Hours: \(todayHours)")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                        .padding(.top)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }
            .padding()
        }
        .onAppear {
            loadData()
        }
        .alert("Set Total Target Hours", isPresented: $showingTargetDialog) {
            TextField("Hours", text: $newTargetHours)
                .keyboardType(.numberPad)
            TextField("Minutes", text: $newTargetMinutes)
                .keyboardType(.numberPad)
            Button("Save") {
                setTargetHours()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Example: 500 hours total for OJT period")
        }
        .alert("Lunch Break Deduction", isPresented: $showingLunchDialog) {
            Button("YES") {
                deductLunch = true
                UserDefaults.standard.set(true, forKey: "lunch_deduct_\(authService.currentUser?.id ?? "")_\(currentDate)")
                showToast(message: "1 hour will be deducted for lunch break")
            }
            Button("NO", role: .cancel) {
                deductLunch = false
                UserDefaults.standard.set(false, forKey: "lunch_deduct_\(authService.currentUser?.id ?? "")_\(currentDate)")
                showToast(message: "No lunch break deduction")
            }
        } message: {
            Text("Do you want to auto deduct 1 hour for lunch break after time out?")
        }
    }
    
    private func loadData() {
        currentDate = dateFormatter.string(from: Date())
        loadUserProgress()
        loadTodayAttendance()
    }
    
    private func loadUserProgress() {
        guard let userId = authService.currentUser?.id else { return }
        if let profile = dbService.getProfile(userId: userId) {
            DispatchQueue.main.async {
                self.totalCompleted = profile.totalCompletedHours
                self.totalRemaining = profile.remainingTotalHours
                self.targetTotal = profile.totalTargetHours
            }
        }
    }
    
    private func loadTodayAttendance() {
        guard let userId = authService.currentUser?.id else { return }
        if let attendance = dbService.getAttendanceByDate(userId: userId, date: currentDate) {
            DispatchQueue.main.async {
                self.timeIn = attendance.timeIn ?? "--:--:--"
                self.timeOut = attendance.timeOut ?? "--:--:--"
                self.todayHours = attendance.totalHours
                self.isTimedIn = attendance.timeIn != nil && !attendance.timeIn!.isEmpty
                self.isTimedOut = attendance.timeOut != nil && !attendance.timeOut!.isEmpty
                self.deductLunch = UserDefaults.standard.bool(forKey: "lunch_deduct_\(userId)_\(currentDate)")
            }
        }
    }
    
    private func timeInAction() {
        let timeInValue = timeFormatter.string(from: Date())
        guard let userId = authService.currentUser?.id else { return }
        
        if let existing = dbService.getAttendanceByDate(userId: userId, date: currentDate) {
            dbService.updateAttendance(id: existing.id, userId: userId, timeIn: timeInValue, timeOut: "", totalHours: "00:00:00", remainingHours: "")
        } else {
            dbService.insertAttendance(userId: userId, date: currentDate, timeIn: timeInValue, timeOut: "", totalHours: "00:00:00", remainingHours: "")
        }
        
        DispatchQueue.main.async {
            self.timeIn = timeInValue
            self.isTimedIn = true
            self.isTimedOut = false
            self.showingLunchDialog = true
        }
    }
    
    private func timeOutAction() {
        let timeOutValue = timeFormatter.string(from: Date())
        guard let userId = authService.currentUser?.id else { return }
        
        guard let timeInDate = timeFormatter.date(from: timeIn),
              let timeOutDate = timeFormatter.date(from: timeOutValue) else { return }
        
        let diff = timeOutDate.timeIntervalSince(timeInDate)
        let hours = Int(diff) / 3600
        let minutes = (Int(diff) % 3600) / 60
        let seconds = Int(diff) % 60
        var rawTotalHours = String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        
        if deductLunch {
            rawTotalHours = subtractOneHour(rawTotalHours)
        }
        
        if let existing = dbService.getAttendanceByDate(userId: userId, date: currentDate) {
            let currentTotalCompleted = self.totalCompleted
            let newTotalCompleted = addTime(time1: currentTotalCompleted, time2: rawTotalHours)
            let newRemaining = subtractTime(target: targetTotal, completed: newTotalCompleted)
            
            dbService.updateTotalCompletedHours(userId: userId, newTotal: newTotalCompleted)
            dbService.updateRemainingTotalHours(userId: userId, newRemaining: newRemaining)
            dbService.updateAttendance(id: existing.id, userId: userId, timeIn: timeIn, timeOut: timeOutValue, totalHours: rawTotalHours, remainingHours: newRemaining)
            
            DispatchQueue.main.async {
                self.timeOut = timeOutValue
                self.todayHours = rawTotalHours
                self.totalCompleted = newTotalCompleted
                self.totalRemaining = newRemaining
                self.isTimedOut = true
                self.isTimedIn = false
            }
        }
    }
    
    private func setTargetHours() {
        let hours = Int(newTargetHours) ?? 0
        let minutes = Int(newTargetMinutes) ?? 0
        let target = String(format: "%02d:%02d:00", hours, minutes)
        
        guard let userId = authService.currentUser?.id else { return }
        dbService.updateProfile(userId: userId, totalTargetHours: target)
        
        DispatchQueue.main.async {
            self.targetTotal = target
            self.totalRemaining = target
            self.showingTargetDialog = false
            self.newTargetHours = ""
            self.newTargetMinutes = ""
        }
    }
    
    // MARK: - Time Computation Methods
    private func addTime(time1: String, time2: String) -> String {
        func toSeconds(_ time: String) -> Int {
            let parts = time.split(separator: ":").map { Int($0) ?? 0 }
            let hours = parts.count > 0 ? parts[0] : 0
            let minutes = parts.count > 1 ? parts[1] : 0
            let seconds = parts.count > 2 ? parts[2] : 0
            return (hours * 3600) + (minutes * 60) + seconds
        }
        
        func fromSeconds(_ totalSeconds: Int) -> String {
            let hours = totalSeconds / 3600
            let minutes = (totalSeconds % 3600) / 60
            let seconds = totalSeconds % 60
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
        
        let totalSeconds = toSeconds(time1) + toSeconds(time2)
        return fromSeconds(totalSeconds)
    }
    
    private func subtractTime(target: String, completed: String) -> String {
        func toSeconds(_ time: String) -> Int {
            let parts = time.split(separator: ":").map { Int($0) ?? 0 }
            let hours = parts.count > 0 ? parts[0] : 0
            let minutes = parts.count > 1 ? parts[1] : 0
            let seconds = parts.count > 2 ? parts[2] : 0
            return (hours * 3600) + (minutes * 60) + seconds
        }
        
        func fromSeconds(_ totalSeconds: Int) -> String {
            let hours = totalSeconds / 3600
            let minutes = (totalSeconds % 3600) / 60
            let seconds = totalSeconds % 60
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
        
        var diffSeconds = toSeconds(target) - toSeconds(completed)
        if diffSeconds < 0 { diffSeconds = 0 }
        return fromSeconds(diffSeconds)
    }
    
    private func subtractOneHour(_ time: String) -> String {
        func toSeconds(_ time: String) -> Int {
            let parts = time.split(separator: ":").map { Int($0) ?? 0 }
            let hours = parts.count > 0 ? parts[0] : 0
            let minutes = parts.count > 1 ? parts[1] : 0
            let seconds = parts.count > 2 ? parts[2] : 0
            return (hours * 3600) + (minutes * 60) + seconds
        }
        
        func fromSeconds(_ totalSeconds: Int) -> String {
            let hours = totalSeconds / 3600
            let minutes = (totalSeconds % 3600) / 60
            let seconds = totalSeconds % 60
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
        
        var diffSeconds = toSeconds(time) - 3600
        if diffSeconds < 0 { diffSeconds = 0 }
        return fromSeconds(diffSeconds)
    }
    
    private func showToast(message: String) {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else { return }
        
        let toastLabel = UILabel()
        toastLabel.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        toastLabel.textColor = UIColor.white
        toastLabel.textAlignment = .center
        toastLabel.font = .systemFont(ofSize: 14)
        toastLabel.text = message
        toastLabel.alpha = 1.0
        toastLabel.layer.cornerRadius = 10
        toastLabel.clipsToBounds = true
        toastLabel.numberOfLines = 0
        
        let maxWidth = window.frame.width - 40
        let size = (message as NSString).boundingRect(with: CGSize(width: maxWidth, height: 100),
                                                       options: .usesLineFragmentOrigin,
                                                       attributes: [.font: toastLabel.font as Any],
                                                       context: nil)
        toastLabel.frame = CGRect(x: window.frame.width / 2 - (size.width + 20) / 2,
                                   y: window.frame.height - 100,
                                   width: size.width + 20,
                                   height: size.height + 20)
        
        window.addSubview(toastLabel)
        
        UIView.animate(withDuration: 2.0, delay: 0.1, options: .curveEaseOut) {
            toastLabel.alpha = 0.0
        } completion: { _ in
            toastLabel.removeFromSuperview()
        }
    }
}
