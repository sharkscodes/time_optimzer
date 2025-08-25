import Foundation
import AVFoundation
import SwiftUI
import AudioToolbox

class AlarmManager: NSObject, ObservableObject {
    @Published var isAlarmPlaying = false
    @Published var currentAlarmActivity: Activity?
    
    private var audioPlayer: AVAudioPlayer?
    private var timer: Timer?
    private var alarmCheckTimer: Timer?
    private var activityManager: ActivityManager?
    private var lastTriggeredAlarmDate: Date?
    
    override init() {
        super.init()
        setupAudioSession()
        startAlarmMonitoring()
        setupAppStateNotifications()
    }
    
    func setActivityManager(_ manager: ActivityManager) {
        self.activityManager = manager
    }
    
    private func setupAppStateNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
    }
    
    @objc private func appDidBecomeActive() {
        startAlarmMonitoring()
        checkForMissedAlarms()
    }
    
    @objc private func appWillResignActive() {
        stopAlarmMonitoring()
    }
    
    private func startAlarmMonitoring() {
        stopAlarmMonitoring() // Stop existing timer
        
        alarmCheckTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.checkForActiveAlarms()
        }
    }
    
    private func stopAlarmMonitoring() {
        alarmCheckTimer?.invalidate()
        alarmCheckTimer = nil
    }
    
    private func checkForActiveAlarms() {
        guard let activities = activityManager?.activities else { return }
        
        let now = Date()
        let calendar = Calendar.current
        let currentTime = calendar.dateComponents([.hour, .minute], from: now)
        
        // Don't trigger alarms if we already triggered one in the last minute
        if let lastTriggered = lastTriggeredAlarmDate,
           now.timeIntervalSince(lastTriggered) < 60 {
            return
        }
        
        for activity in activities {
            guard activity.isActive,
                  activity.reminderEnabled,
                  let alarmTime = activity.reminderTime,
                  !activity.completedToday else { continue }
            
            let alarmComponents = calendar.dateComponents([.hour, .minute], from: alarmTime)
            
            // Check if current time matches alarm time (within 1 minute window)
            if currentTime.hour == alarmComponents.hour &&
               currentTime.minute == alarmComponents.minute &&
               !isAlarmPlaying {
                
                // Trigger the alarm
                triggerAlarm(for: activity)
                break // Only trigger one alarm at a time
            }
        }
    }
    
    private func checkForMissedAlarms() {
        guard let activities = activityManager?.activities else { return }
        
        let now = Date()
        let calendar = Calendar.current
        let currentTime = calendar.dateComponents([.hour, .minute], from: now)
        
        for activity in activities {
            guard activity.isActive,
                  activity.reminderEnabled,
                  let alarmTime = activity.reminderTime,
                  !activity.completedToday else { continue }
            
            let alarmComponents = calendar.dateComponents([.hour, .minute], from: alarmTime)
            
            // Check if alarm time was within the last 5 minutes
            if let alarmHour = alarmComponents.hour,
               let alarmMinute = alarmComponents.minute,
               let currentHour = currentTime.hour,
               let currentMinute = currentTime.minute {
                
                let alarmTotalMinutes = alarmHour * 60 + alarmMinute
                let currentTotalMinutes = currentHour * 60 + currentMinute
                let timeDifference = currentTotalMinutes - alarmTotalMinutes
                
                // If alarm was 0-5 minutes ago and not playing, trigger it
                if timeDifference >= 0 && timeDifference <= 5 && !isAlarmPlaying {
                    triggerAlarm(for: activity)
                    break
                }
            }
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        stopAlarmMonitoring()
    }
    
    private func setupAudioSession() {
        do {
            // Set category to playback with options to override silent mode
            try AVAudioSession.sharedInstance().setCategory(
                .playback, 
                mode: .default, 
                options: [.defaultToSpeaker, .overrideMutedMicrophoneInterruption]
            )
            try AVAudioSession.sharedInstance().setActive(true)
            print("Audio session setup successful")
        } catch {
            print("Failed to setup audio session: \(error)")
        }
    }
    
    func triggerAlarm(for activity: Activity) {
        DispatchQueue.main.async {
            guard !self.isAlarmPlaying else { return }
            
            self.currentAlarmActivity = activity
            self.isAlarmPlaying = true
            self.lastTriggeredAlarmDate = Date()
            
            self.playAlarmSound()
            self.startAlarmTimer()
        }
    }
    
    private func playAlarmSound() {
        print("Attempting to play alarm sound...")
        
        // First try to use system alarm sound
        playSystemAlarmSound()
        
        // Try to generate and play a custom sound
        if let generatedSoundURL = SoundGenerator.generateAlarmSound() {
            do {
                audioPlayer = try AVAudioPlayer(contentsOf: generatedSoundURL)
                audioPlayer?.numberOfLoops = -1 // Loop indefinitely
                audioPlayer?.volume = 1.0
                audioPlayer?.play()
                print("Playing generated alarm sound")
            } catch {
                print("Failed to play generated alarm sound: \(error)")
            }
        }
        
        // Also try bundled sound files if available
        if let soundURL = Bundle.main.url(forResource: "alarm_sound", withExtension: "mp3") ??
                          Bundle.main.url(forResource: "alarm_sound", withExtension: "wav") ??
                          Bundle.main.url(forResource: "alarm_sound", withExtension: "caf") {
            
            do {
                let secondPlayer = try AVAudioPlayer(contentsOf: soundURL)
                secondPlayer.numberOfLoops = -1
                secondPlayer.volume = 0.8
                secondPlayer.play()
                print("Playing custom alarm sound from bundle")
            } catch {
                print("Failed to play bundled alarm sound: \(error)")
            }
        } else {
            print("No bundled alarm sound found")
        }
    }
    
    private func playSystemAlarmSound() {
        // Play multiple system sounds in sequence for maximum attention
        let alarmSounds: [SystemSoundID] = [
            1005, // System alarm sound
            1013, // System tweet sound  
            1016, // System alert sound
            1020, // System anticipate sound
        ]
        
        var soundIndex = 0
        timer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { _ in
            let sound = alarmSounds[soundIndex % alarmSounds.count]
            AudioServicesPlaySystemSound(sound)
            soundIndex += 1
        }
        
        // Also vibrate if available
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
    }
    
    private func startAlarmTimer() {
        // Auto-stop alarm after 60 seconds if not manually stopped
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) {
            if self.isAlarmPlaying {
                self.stopAlarm()
            }
        }
    }
    
    func stopAlarm() {
        print("Stopping alarm")
        
        DispatchQueue.main.async {
            self.isAlarmPlaying = false
            self.currentAlarmActivity = nil
            self.lastTriggeredAlarmDate = Date() // Prevent immediate retriggers
            
            self.audioPlayer?.stop()
            self.audioPlayer = nil
            
            self.timer?.invalidate()
            self.timer = nil
            
            print("Alarm stopped successfully")
        }
    }
    
    func snoozeAlarm(minutes: Int = 5) {
        print("Snoozing alarm for \(minutes) minutes")
        
        DispatchQueue.main.async {
            guard let activity = self.currentAlarmActivity else { 
                print("No current alarm activity to snooze")
                return 
            }
            
            print("Stopping current alarm and scheduling snooze")
            
            // Stop the current alarm
            self.isAlarmPlaying = false
            self.currentAlarmActivity = nil
            self.lastTriggeredAlarmDate = Date() // Prevent immediate retriggers
            
            self.audioPlayer?.stop()
            self.audioPlayer = nil
            
            self.timer?.invalidate()
            self.timer = nil
            
            print("Alarm stopped successfully")
            
            // Schedule a new alarm in 'minutes' time
            DispatchQueue.main.asyncAfter(deadline: .now() + TimeInterval(minutes * 60)) {
                print("Snooze period ended, triggering alarm again")
                // Reset the trigger date so snooze alarm can fire
                self.lastTriggeredAlarmDate = nil
                self.triggerAlarm(for: activity)
            }
        }
    }
}