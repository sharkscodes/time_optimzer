import Foundation
import UserNotifications
import SwiftUI
import EventKit

class NotificationManager: NSObject, ObservableObject {
    @Published var hasPermission = false
    @Published var calendarPermission = false
    
    private let eventStore = EKEventStore()
    
    override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
        requestCalendarPermission()
    }
    
    private func requestCalendarPermission() {
        eventStore.requestAccess(to: .reminder) { granted, error in
            DispatchQueue.main.async {
                self.calendarPermission = granted
            }
        }
    }
    
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound, .timeSensitive, .criticalAlert]) { granted, _ in
            DispatchQueue.main.async {
                self.hasPermission = granted
                if granted {
                    self.scheduleDefaultAlarms()
                }
            }
        }
    }
    
    private func scheduleDefaultAlarms() {
        let alarmTimes = [
            (8, 0, "Morning Check-in", "Time to start your day with some healthy activities!"),
            (12, 0, "Midday Check-in", "How's your progress? Log your completed activities."),
            (16, 0, "Afternoon Check-in", "Keep up the momentum! Check off your activities."),
            (20, 0, "Evening Check-in", "Wrap up your day - log your final activities."),
            (22, 0, "Daily Review", "Review your day and see your score!")
        ]
        
        for (hour, minute, title, body) in alarmTimes {
            scheduleRepeatingNotification(
                identifier: "alarm_\(hour)_\(minute)",
                title: title,
                body: body,
                hour: hour,
                minute: minute
            )
        }
    }
    
    func scheduleRepeatingNotification(identifier: String, title: String, body: String, hour: Int, minute: Int) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.categoryIdentifier = "ACTIVITY_REMINDER"
        
        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Error scheduling notification: \(error)")
            }
        }
    }
    
    func cancelAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
    
    func scheduleCustomReminder(for activity: Activity, at date: Date) {
        let content = UNMutableNotificationContent()
        content.title = "Activity Reminder"
        content.body = "Time to complete: \(activity.name)"
        content.sound = .default
        content.userInfo = ["activityId": activity.id.uuidString]
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: date.timeIntervalSinceNow, repeats: false)
        let request = UNNotificationRequest(
            identifier: "activity_\(activity.id.uuidString)_\(date.timeIntervalSince1970)",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request)
    }
    
    func scheduleActivityAlarm(for activity: Activity) {
        guard let alarmTime = activity.reminderTime, activity.reminderEnabled else { return }
        
        let content = UNMutableNotificationContent()
        content.title = "🚨 URGENT ALARM 🚨"
        content.body = "⏰ TIME TO COMPLETE: \(activity.name.uppercased())!"
        content.sound = .defaultCritical // Use critical sound for maximum attention
        content.categoryIdentifier = "ACTIVITY_ALARM"
        content.userInfo = ["activityId": activity.id.uuidString, "isAlarm": true]
        content.interruptionLevel = .critical // Highest priority
        content.relevanceScore = 1.0 // Maximum relevance
        
        // Add action buttons - all bring app to foreground
        let openAlarmAction = UNNotificationAction(
            identifier: "OPEN_ALARM_ACTION",
            title: "🚨 OPEN ALARM",
            options: [.foreground, .authenticationRequired]
        )
        let completeAction = UNNotificationAction(
            identifier: "COMPLETE_ACTION",
            title: "✅ Complete Now",
            options: [.foreground]
        )
        let snoozeAction = UNNotificationAction(
            identifier: "SNOOZE_ACTION",
            title: "😴 Snooze 5min",
            options: [.foreground]
        )
        
        let alarmCategory = UNNotificationCategory(
            identifier: "ACTIVITY_ALARM",
            actions: [openAlarmAction, completeAction, snoozeAction],
            intentIdentifiers: [],
            options: [.customDismissAction, .hiddenPreviewsShowTitle]
        )
        
        UNUserNotificationCenter.current().setNotificationCategories([alarmCategory])
        
        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents([.hour, .minute], from: alarmTime)
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(
            identifier: "daily_alarm_\(activity.id.uuidString)",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Error scheduling activity alarm: \(error)")
            }
        }
    }
    
    func snoozeActivityAlarm(for activity: Activity, minutes: Int = 5) {
        let content = UNMutableNotificationContent()
        content.title = "⏰ Activity Alarm (Snoozed)"
        content.body = "ALARM: Time to complete \(activity.name)!"
        content.sound = UNNotificationSound(named: UNNotificationSoundName("alarm_sound.caf"))
        content.categoryIdentifier = "ACTIVITY_ALARM"
        content.userInfo = ["activityId": activity.id.uuidString, "isAlarm": true]
        content.interruptionLevel = .timeSensitive
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(minutes * 60), repeats: false)
        let request = UNNotificationRequest(
            identifier: "snoozed_alarm_\(activity.id.uuidString)_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request)
    }
    
    func cancelActivityAlarm(for activity: Activity) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [
                "daily_alarm_\(activity.id.uuidString)",
                "daily_reminder_\(activity.id.uuidString)"
            ]
        )
        
        // Also cancel any snoozed alarms for this activity
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            let snoozeIdentifiers = requests
                .filter { $0.identifier.contains("snoozed_alarm_\(activity.id.uuidString)") }
                .map { $0.identifier }
            
            if !snoozeIdentifiers.isEmpty {
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: snoozeIdentifiers)
            }
        }
    }
    
    func triggerTestAlarm(for activity: Activity) {
        let content = UNMutableNotificationContent()
        content.title = "🚨 TEST ALARM 🚨"
        content.body = "⏰ TESTING: \(activity.name.uppercased())!"
        content.sound = .defaultCritical
        content.categoryIdentifier = "ACTIVITY_ALARM"
        content.userInfo = ["activityId": activity.id.uuidString, "isAlarm": true]
        content.interruptionLevel = .critical
        content.relevanceScore = 1.0
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "test_alarm_\(activity.id.uuidString)",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Error scheduling test alarm: \(error)")
            }
        }
    }
}

extension NotificationManager: UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // For alarm notifications, show with full prominence and auto-trigger alarm
        if notification.request.content.userInfo["isAlarm"] as? Bool == true {
            // Auto-trigger the alarm when notification appears while app is in foreground
            if let activityIdString = notification.request.content.userInfo["activityId"] as? String,
               let activityId = UUID(uuidString: activityIdString) {
                
                // Delay slightly to ensure the notification is processed
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    NotificationCenter.default.post(
                        name: NSNotification.Name("TriggerActivityAlarm"),
                        object: nil,
                        userInfo: ["activityId": activityId]
                    )
                }
            }
            
            completionHandler([.alert, .badge, .sound, .banner])
        } else {
            completionHandler([.alert, .badge, .sound])
        }
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        let userInfo = response.notification.request.content.userInfo
        
        if let activityIdString = userInfo["activityId"] as? String,
           let activityId = UUID(uuidString: activityIdString) {
            
            switch response.actionIdentifier {
            case "OPEN_ALARM_ACTION", UNNotificationDefaultActionIdentifier:
                // User tapped notification or open alarm button - trigger the actual alarm
                NotificationCenter.default.post(
                    name: NSNotification.Name("TriggerActivityAlarm"),
                    object: nil,
                    userInfo: ["activityId": activityId]
                )
                
            case "COMPLETE_ACTION":
                // Complete the activity and trigger alarm UI to show completion
                NotificationCenter.default.post(
                    name: NSNotification.Name("CompleteActivityFromAlarm"),
                    object: nil,
                    userInfo: ["activityId": activityId]
                )
                NotificationCenter.default.post(
                    name: NSNotification.Name("TriggerActivityAlarm"),
                    object: nil,
                    userInfo: ["activityId": activityId]
                )
                
            case "SNOOZE_ACTION":
                // Snooze and show alarm UI
                NotificationCenter.default.post(
                    name: NSNotification.Name("SnoozeActivityAlarm"),
                    object: nil,
                    userInfo: ["activityId": activityId]
                )
                NotificationCenter.default.post(
                    name: NSNotification.Name("TriggerActivityAlarm"),
                    object: nil,
                    userInfo: ["activityId": activityId]
                )
                
            case "DISMISS_ACTION", UNNotificationDismissActionIdentifier:
                // Just dismiss, no action needed
                break
                
            default:
                // For any other action, also trigger the alarm
                NotificationCenter.default.post(
                    name: NSNotification.Name("TriggerActivityAlarm"),
                    object: nil,
                    userInfo: ["activityId": activityId]
                )
            }
        }
        
        completionHandler()
    }
}