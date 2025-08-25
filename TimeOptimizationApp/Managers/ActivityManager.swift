import Foundation
import SwiftUI

class ActivityManager: ObservableObject {
    @Published var activities: [Activity] = []
    @Published var dailyScores: [DailyScore] = []
    @Published var currentScore: Double = 0.0
    
    private let userDefaults = UserDefaults.standard
    private let activitiesKey = "SavedActivities"
    private let scoresKey = "DailyScores"
    private var notificationManager: NotificationManager?
    private var alarmManager: AlarmManager?
    
    func setNotificationManager(_ manager: NotificationManager) {
        self.notificationManager = manager
    }
    
    func setAlarmManager(_ manager: AlarmManager) {
        self.alarmManager = manager
    }
    
    init() {
        loadActivities()
        loadDailyScores()
        setupDefaultActivities()
        calculateTodayScore()
        setupNotificationObservers()
    }
    
    private func setupNotificationObservers() {
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("CompleteActivityFromAlarm"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let activityId = notification.userInfo?["activityId"] as? UUID,
               let activity = self?.activities.first(where: { $0.id == activityId }) {
                self?.completeActivity(activity)
                self?.alarmManager?.stopAlarm()
            }
        }
        
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("SnoozeActivityAlarm"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let activityId = notification.userInfo?["activityId"] as? UUID,
               let activity = self?.activities.first(where: { $0.id == activityId }) {
                self?.alarmManager?.snoozeAlarm()
            }
        }
        
        // New observer for triggering actual alarm from notification
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("TriggerActivityAlarm"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let activityId = notification.userInfo?["activityId"] as? UUID,
               let activity = self?.activities.first(where: { $0.id == activityId }) {
                self?.alarmManager?.triggerAlarm(for: activity)
            }
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    private func setupDefaultActivities() {
        if activities.isEmpty {
            activities = [
                Activity(name: "Morning Exercise", category: .health, targetFrequency: 1, pointValue: 2),
                Activity(name: "Drink 8 Glasses of Water", category: .health, targetFrequency: 1, pointValue: 1),
                Activity(name: "Complete Work Tasks", category: .productivity, targetFrequency: 1, pointValue: 3),
                Activity(name: "Read for 30 minutes", category: .learning, targetFrequency: 1, pointValue: 2),
                Activity(name: "Connect with Family/Friends", category: .social, targetFrequency: 1, pointValue: 1),
                Activity(name: "Meditation/Mindfulness", category: .selfCare, targetFrequency: 1, pointValue: 1)
            ]
            saveActivities()
        }
    }
    
    func completeActivity(_ activity: Activity) {
        if let index = activities.firstIndex(where: { $0.id == activity.id }) {
            activities[index].completedToday = true
            activities[index].lastCompleted = Date()
            saveActivities()
            calculateTodayScore()
        }
    }
    
    func uncompleteActivity(_ activity: Activity) {
        if let index = activities.firstIndex(where: { $0.id == activity.id }) {
            activities[index].completedToday = false
            saveActivities()
            calculateTodayScore()
        }
    }
    
    func toggleActivityActive(_ activity: Activity) {
        if let index = activities.firstIndex(where: { $0.id == activity.id }) {
            activities[index].isActive.toggle()
            saveActivities()
            calculateTodayScore()
        }
    }
    
    func updateActivityAlarm(_ activity: Activity, time: Date?, enabled: Bool) {
        if let index = activities.firstIndex(where: { $0.id == activity.id }) {
            let oldEnabled = activities[index].reminderEnabled
            activities[index].reminderTime = time
            activities[index].reminderEnabled = enabled
            saveActivities()
            
            if oldEnabled {
                notificationManager?.cancelActivityAlarm(for: activity)
            }
            
            if enabled {
                notificationManager?.scheduleActivityAlarm(for: activities[index])
            }
        }
    }
    
    func snoozeActivityAlarm(_ activityId: UUID) {
        if let activity = activities.first(where: { $0.id == activityId }) {
            notificationManager?.snoozeActivityAlarm(for: activity)
        }
    }
    
    func resetDailyActivities() {
        for index in activities.indices {
            activities[index].completedToday = false
        }
        saveActivities()
        calculateTodayScore()
    }
    
    private func calculateTodayScore() {
        let activeActivities = activities.filter { $0.isActive }
        let completedPoints = activeActivities.filter { $0.completedToday }.reduce(0) { $0 + $1.pointValue }
        let totalPoints = activeActivities.reduce(0) { $0 + $1.pointValue }
        
        currentScore = totalPoints > 0 ? Double(completedPoints) / Double(totalPoints) * 10.0 : 0.0
        
        let today = Calendar.current.startOfDay(for: Date())
        let todayScore = DailyScore(
            date: today,
            score: currentScore,
            completedActivities: activities.filter { $0.completedToday }.map { $0.id },
            totalPossiblePoints: totalPoints,
            earnedPoints: completedPoints
        )
        
        if let existingIndex = dailyScores.firstIndex(where: { Calendar.current.isDate($0.date, inSameDayAs: today) }) {
            dailyScores[existingIndex] = todayScore
        } else {
            dailyScores.append(todayScore)
        }
        
        saveDailyScores()
    }
    
    private func saveActivities() {
        if let encoded = try? JSONEncoder().encode(activities) {
            userDefaults.set(encoded, forKey: activitiesKey)
        }
    }
    
    private func loadActivities() {
        if let data = userDefaults.data(forKey: activitiesKey),
           let decoded = try? JSONDecoder().decode([Activity].self, from: data) {
            activities = decoded
        }
    }
    
    private func saveDailyScores() {
        if let encoded = try? JSONEncoder().encode(dailyScores) {
            userDefaults.set(encoded, forKey: scoresKey)
        }
    }
    
    private func loadDailyScores() {
        if let data = userDefaults.data(forKey: scoresKey),
           let decoded = try? JSONDecoder().decode([DailyScore].self, from: data) {
            dailyScores = decoded
        }
    }
}