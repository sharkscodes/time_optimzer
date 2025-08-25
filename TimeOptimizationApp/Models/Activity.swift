import Foundation

struct Activity: Identifiable, Codable {
    let id = UUID()
    let name: String
    let category: ActivityCategory
    let targetFrequency: Int
    let pointValue: Int
    var completedToday: Bool = false
    var lastCompleted: Date?
    var isActive: Bool = true
    var reminderTime: Date?
    var reminderEnabled: Bool = false
    
    enum ActivityCategory: String, CaseIterable, Codable {
        case health = "Health"
        case productivity = "Productivity"
        case learning = "Learning"
        case social = "Social"
        case selfCare = "Self Care"
        
        var color: String {
            switch self {
            case .health: return "green"
            case .productivity: return "blue"
            case .learning: return "purple"
            case .social: return "orange"
            case .selfCare: return "pink"
            }
        }
    }
}

struct DailyScore: Identifiable, Codable {
    let id = UUID()
    let date: Date
    let score: Double
    let completedActivities: [UUID]
    let totalPossiblePoints: Int
    let earnedPoints: Int
}

struct AlarmSchedule: Identifiable, Codable {
    let id = UUID()
    let time: Date
    let activity: Activity
    var isEnabled: Bool = true
    var lastTriggered: Date?
}