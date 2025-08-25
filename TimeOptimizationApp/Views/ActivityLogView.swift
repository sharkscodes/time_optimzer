import SwiftUI

struct ActivityLogView: View {
    @EnvironmentObject var activityManager: ActivityManager
    @State private var showingAddActivity = false
    
    var body: some View {
        NavigationView {
            List {
                ForEach(Activity.ActivityCategory.allCases, id: \.self) { category in
                    Section(header: Text(category.rawValue)) {
                        ForEach(activitiesForCategory(category)) { activity in
                            ActivityRowView(activity: activity)
                        }
                    }
                }
            }
            .navigationTitle("Activities")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        showingAddActivity = true
                    }
                }
            }
            .sheet(isPresented: $showingAddActivity) {
                AddActivityView()
            }
        }
    }
    
    private func activitiesForCategory(_ category: Activity.ActivityCategory) -> [Activity] {
        activityManager.activities.filter { $0.category == category }
    }
}

struct ActivityRowView: View {
    let activity: Activity
    @EnvironmentObject var activityManager: ActivityManager
    @EnvironmentObject var notificationManager: NotificationManager
    @State private var showingActivityDetail = false
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(activity.name)
                        .font(.headline)
                        .opacity(activity.isActive ? 1.0 : 0.5)
                        .strikethrough(!activity.isActive)
                    
                    if activity.reminderEnabled {
                        Image(systemName: "alarm.fill")
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                
                HStack {
                    Text("\(activity.pointValue) points")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if let alarmTime = activity.reminderTime, activity.reminderEnabled {
                        Text("• ⏰ \(alarmTime, formatter: timeFormatter)")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }
            
            Spacer()
            
            HStack(spacing: 16) {
                if activity.isActive {
                    if activity.completedToday {
                        Button(action: {
                            activityManager.uncompleteActivity(activity)
                        }) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.title2)
                        }
                        .buttonStyle(PlainButtonStyle())
                    } else {
                        Button(action: {
                            activityManager.completeActivity(activity)
                        }) {
                            Image(systemName: "circle")
                                .foregroundColor(.gray)
                                .font(.title2)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                } else {
                    Image(systemName: "minus.circle")
                        .foregroundColor(.red)
                        .font(.title2)
                }
                
                Button(action: {
                    showingActivityDetail = true
                }) {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.blue)
                        .font(.title2)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.vertical, 4)
        .sheet(isPresented: $showingActivityDetail) {
            ActivityDetailView(activity: activity)
        }
    }
    
    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter
    }
}

struct AddActivityView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var activityManager: ActivityManager
    
    @State private var name = ""
    @State private var selectedCategory = Activity.ActivityCategory.productivity
    @State private var pointValue = 1
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Activity Details")) {
                    TextField("Activity Name", text: $name)
                    
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(Activity.ActivityCategory.allCases, id: \.self) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                    
                    Stepper("Point Value: \(pointValue)", value: $pointValue, in: 1...5)
                }
            }
            .navigationTitle("New Activity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        let newActivity = Activity(
                            name: name,
                            category: selectedCategory,
                            targetFrequency: 1,
                            pointValue: pointValue
                        )
                        activityManager.activities.append(newActivity)
                        presentationMode.wrappedValue.dismiss()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
}

struct ActivityDetailView: View {
    let activity: Activity
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var activityManager: ActivityManager
    @EnvironmentObject var notificationManager: NotificationManager
    
    @State private var reminderEnabled: Bool
    @State private var reminderTime: Date
    @State private var isActive: Bool
    
    init(activity: Activity) {
        self.activity = activity
        _reminderEnabled = State(initialValue: activity.reminderEnabled)
        _reminderTime = State(initialValue: activity.reminderTime ?? Date())
        _isActive = State(initialValue: activity.isActive)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Activity Info")) {
                    HStack {
                        Text("Name")
                        Spacer()
                        Text(activity.name)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Category")
                        Spacer()
                        Text(activity.category.rawValue)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Points")
                        Spacer()
                        Text("\(activity.pointValue)")
                            .foregroundColor(.secondary)
                    }
                }
                
                Section(header: Text("Status")) {
                    Toggle("Activity Enabled", isOn: $isActive)
                        .onChange(of: isActive) { newValue in
                            activityManager.toggleActivityActive(activity)
                        }
                    
                    if activity.completedToday {
                        HStack {
                            Text("Status")
                            Spacer()
                            Text("Completed Today")
                                .foregroundColor(.green)
                        }
                    }
                }
                
                Section(header: Text("Daily Alarm")) {
                    Toggle("Enable Alarm", isOn: $reminderEnabled)
                    
                    if reminderEnabled {
                        DatePicker("Alarm Time", selection: $reminderTime, displayedComponents: .hourAndMinute)
                        
                        Text("Alarm will sound daily at this time with snooze options")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Section {
                    Button("Save Changes") {
                        if reminderEnabled {
                            activityManager.updateActivityAlarm(activity, time: reminderTime, enabled: true)
                        } else {
                            activityManager.updateActivityAlarm(activity, time: nil, enabled: false)
                        }
                        presentationMode.wrappedValue.dismiss()
                    }
                    .disabled(!notificationManager.hasPermission && reminderEnabled)
                    
                    if !notificationManager.hasPermission && reminderEnabled {
                        Text("Please enable notifications in Settings to use alarms")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                
                Section {
                    Button("Test Alarm Interface") {
                        NotificationCenter.default.post(
                            name: NSNotification.Name("TriggerActivityAlarm"),
                            object: nil,
                            userInfo: ["activityId": activity.id]
                        )
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.red)
                    
                    Button("Test Notification Alarm") {
                        notificationManager.triggerTestAlarm(for: activity)
                        presentationMode.wrappedValue.dismiss()
                    }
                    .foregroundColor(.orange)
                    
                    Text("First button shows red alarm immediately. Second button sends notification that triggers alarm.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Activity Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
    }
}