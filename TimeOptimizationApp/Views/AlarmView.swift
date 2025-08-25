import SwiftUI

struct AlarmView: View {
    let activity: Activity
    @ObservedObject var alarmManager: AlarmManager
    @ObservedObject var activityManager: ActivityManager
    @State private var isShaking = false
    @State private var pulseScale: CGFloat = 1.0
    
    var body: some View {
        ZStack {
            // Full screen red background
            Color.red.ignoresSafeArea()
            
            VStack(spacing: 40) {
                Spacer()
                
                // Alarm icon with pulsing animation
                Image(systemName: "alarm.fill")
                    .font(.system(size: 120))
                    .foregroundColor(.white)
                    .scaleEffect(pulseScale)
                    .onAppear {
                        withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                            pulseScale = 1.3
                        }
                    }
                
                // Activity name
                VStack(spacing: 15) {
                    Text("ALARM!")
                        .font(.largeTitle)
                        .fontWeight(.black)
                        .foregroundColor(.white)
                        .offset(x: isShaking ? -5 : 5)
                        .onAppear {
                            withAnimation(.easeInOut(duration: 0.1).repeatForever(autoreverses: true)) {
                                isShaking.toggle()
                            }
                        }
                    
                    Text("Time to complete:")
                        .font(.title2)
                        .foregroundColor(.white.opacity(0.9))
                    
                    Text(activity.name)
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                Spacer()
                
                // Action buttons
                VStack(spacing: 20) {
                    // Complete button
                    Button(action: {
                        alarmManager.stopAlarm()
                        activityManager.completeActivity(activity)
                    }) {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title2)
                            Text("Complete Activity")
                                .font(.title2)
                                .fontWeight(.semibold)
                        }
                        .foregroundColor(.green)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(15)
                    }
                    
                    HStack(spacing: 15) {
                        // Snooze button
                        Button(action: {
                            print("Snooze button tapped")
                            alarmManager.snoozeAlarm(minutes: 5)
                        }) {
                            HStack {
                                Image(systemName: "clock.arrow.circlepath")
                                Text("Snooze 5min")
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(.orange)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.white)
                            .cornerRadius(15)
                        }
                        
                        // Stop button
                        Button(action: {
                            print("Stop button tapped")
                            alarmManager.stopAlarm()
                        }) {
                            HStack {
                                Image(systemName: "stop.circle.fill")
                                Text("Stop")
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(.red)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.white)
                            .cornerRadius(15)
                        }
                    }
                }
                .padding(.horizontal, 30)
                .padding(.bottom, 50)
            }
        }
        .onAppear {
            // Ensure the alarm sound is playing
            if !alarmManager.isAlarmPlaying {
                alarmManager.triggerAlarm(for: activity)
            }
        }
    }
}

#Preview {
    AlarmView(
        activity: Activity(
            name: "Morning Exercise",
            category: .health,
            targetFrequency: 1,
            pointValue: 2
        ),
        alarmManager: AlarmManager(),
        activityManager: ActivityManager()
    )
}