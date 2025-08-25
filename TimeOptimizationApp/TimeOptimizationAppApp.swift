import SwiftUI
import UserNotifications

@main
struct TimeOptimizationAppApp: App {
    @StateObject private var notificationManager = NotificationManager()
    @StateObject private var activityManager = ActivityManager()
    @StateObject private var alarmManager = AlarmManager()
    @State private var showSplash = true
    
    var body: some Scene {
        WindowGroup {
            if showSplash {
                SplashView()
                    .onAppear {
                        activityManager.setNotificationManager(notificationManager)
                        activityManager.setAlarmManager(alarmManager)
                        alarmManager.setActivityManager(activityManager)
                        notificationManager.requestPermission()
                        
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                showSplash = false
                            }
                        }
                    }
            } else {
                ZStack {
                    ContentView()
                        .environmentObject(notificationManager)
                        .environmentObject(activityManager)
                        .environmentObject(alarmManager)
                    
                    // Show alarm view when alarm is playing
                    if alarmManager.isAlarmPlaying, let activity = alarmManager.currentAlarmActivity {
                        AlarmView(
                            activity: activity,
                            alarmManager: alarmManager,
                            activityManager: activityManager
                        )
                        .transition(.opacity.combined(with: .scale))
                        .zIndex(1000) // Ensure it appears on top
                    }
                }
            }
        }
    }
}