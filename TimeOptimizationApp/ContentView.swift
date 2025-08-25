import SwiftUI

struct ContentView: View {
    @EnvironmentObject var activityManager: ActivityManager
    @EnvironmentObject var notificationManager: NotificationManager
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Dashboard")
                }
                .tag(0)
            
            ActivityLogView()
                .tabItem {
                    Image(systemName: "list.clipboard")
                    Text("Activities")
                }
                .tag(1)
            
            ScoreView()
                .tabItem {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                    Text("Score")
                }
                .tag(2)
            
            SettingsView()
                .tabItem {
                    Image(systemName: "gearshape.fill")
                    Text("Settings")
                }
                .tag(3)
        }
        .onAppear {
            checkForNewDay()
        }
    }
    
    private func checkForNewDay() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        if let lastScore = activityManager.dailyScores.last,
           !calendar.isDate(lastScore.date, inSameDayAs: today) {
            activityManager.resetDailyActivities()
        }
    }
}

struct DashboardView: View {
    @EnvironmentObject var activityManager: ActivityManager
    @State private var showQuickLog = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    WelcomeCard()
                    
                    QuickScoreCard()
                    
                    PendingActivitiesCard()
                    
                    QuickActionButtons()
                }
                .padding()
            }
            .navigationTitle("Time Optimizer")
            .refreshable {
                activityManager.objectWillChange.send()
            }
        }
    }
}

struct WelcomeCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading) {
                    Text(greeting)
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("Ready to optimize your day?")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "sun.max.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.orange)
            }
        }
        .padding()
        .background(
            LinearGradient(
                colors: [.blue.opacity(0.1), .purple.opacity(0.1)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(15)
    }
    
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good Morning!"
        case 12..<17: return "Good Afternoon!"
        case 17..<22: return "Good Evening!"
        default: return "Good Night!"
        }
    }
}

struct QuickScoreCard: View {
    @EnvironmentObject var activityManager: ActivityManager
    
    var body: some View {
        HStack(spacing: 20) {
            VStack {
                Text(String(format: "%.1f", activityManager.currentScore))
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.blue)
                Text("Today's Score")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Divider()
                .frame(height: 50)
            
            VStack {
                Text("\(completedCount)")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.green)
                Text("Completed")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Divider()
                .frame(height: 50)
            
            VStack {
                Text("\(pendingCount)")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.orange)
                Text("Pending")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(15)
    }
    
    private var completedCount: Int {
        activityManager.activities.filter { $0.isActive && $0.completedToday }.count
    }
    
    private var pendingCount: Int {
        activityManager.activities.filter { $0.isActive && !$0.completedToday }.count
    }
}

struct PendingActivitiesCard: View {
    @EnvironmentObject var activityManager: ActivityManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("Quick Actions")
                .font(.title3)
                .fontWeight(.semibold)
            
            if pendingActivities.isEmpty {
                Text("All activities completed! 🎉")
                    .foregroundColor(.green)
                    .font(.subheadline)
            } else {
                ForEach(pendingActivities.prefix(3)) { activity in
                    Button(action: {
                        activityManager.completeActivity(activity)
                    }) {
                        HStack {
                            Image(systemName: "circle")
                                .foregroundColor(.blue)
                            
                            Text(activity.name)
                                .foregroundColor(.primary)
                            
                            Spacer()
                            
                            Text("+\(activity.pointValue)")
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.2))
                                .cornerRadius(8)
                        }
                    }
                }
                
                if pendingActivities.count > 3 {
                    Text("+ \(pendingActivities.count - 3) more activities")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(15)
    }
    
    private var pendingActivities: [Activity] {
        activityManager.activities.filter { $0.isActive && !$0.completedToday }
    }
}

struct QuickActionButtons: View {
    var body: some View {
        HStack(spacing: 15) {
            NavigationLink(destination: ActivityLogView()) {
                VStack {
                    Image(systemName: "list.clipboard.fill")
                        .font(.title2)
                    Text("All Activities")
                        .font(.caption)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue.opacity(0.1))
                .foregroundColor(.blue)
                .cornerRadius(10)
            }
            
            NavigationLink(destination: ScoreView()) {
                VStack {
                    Image(systemName: "chart.bar.fill")
                        .font(.title2)
                    Text("View Score")
                        .font(.caption)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.green.opacity(0.1))
                .foregroundColor(.green)
                .cornerRadius(10)
            }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var activityManager: ActivityManager
    @EnvironmentObject var notificationManager: NotificationManager
    
    var body: some View {
        NavigationView {
            List {
                Section("Notifications") {
                    HStack {
                        Text("Notifications Enabled")
                        Spacer()
                        Image(systemName: notificationManager.hasPermission ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundColor(notificationManager.hasPermission ? .green : .red)
                    }
                    
                    if !notificationManager.hasPermission {
                        Button("Enable Notifications") {
                            notificationManager.requestPermission()
                        }
                    }
                }
                
                Section("Data") {
                    Button("Reset Today's Activities") {
                        activityManager.resetDailyActivities()
                    }
                    
                    Button("Clear All Data", role: .destructive) {
                        activityManager.activities.removeAll()
                        activityManager.dailyScores.removeAll()
                    }
                }
                
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}