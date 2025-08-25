import SwiftUI
import Charts

struct ScoreView: View {
    @EnvironmentObject var activityManager: ActivityManager
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    TodayScoreCard()
                    
                    WeeklyProgressChart()
                    
                    ActivityBreakdownView()
                }
                .padding()
            }
            .navigationTitle("Your Score")
        }
    }
}

struct TodayScoreCard: View {
    @EnvironmentObject var activityManager: ActivityManager
    
    var body: some View {
        VStack(spacing: 15) {
            Text("Today's Score")
                .font(.title2)
                .fontWeight(.semibold)
            
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.3), lineWidth: 15)
                    .frame(width: 150, height: 150)
                
                Circle()
                    .trim(from: 0, to: activityManager.currentScore / 10.0)
                    .stroke(
                        LinearGradient(
                            colors: [.blue, .green],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 15, lineCap: .round)
                    )
                    .frame(width: 150, height: 150)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 1.0), value: activityManager.currentScore)
                
                VStack {
                    Text(String(format: "%.1f", activityManager.currentScore))
                        .font(.system(size: 36, weight: .bold))
                    Text("/ 10")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }
            }
            
            Text(scoreMessage)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(15)
    }
    
    private var scoreMessage: String {
        switch activityManager.currentScore {
        case 9...10: return "Excellent! You're crushing it today! 🎉"
        case 7..<9: return "Great job! You're doing really well! 👏"
        case 5..<7: return "Good progress! Keep it up! 💪"
        case 3..<5: return "You're getting there! Don't give up! 🌱"
        default: return "Every journey starts with a single step! 🚀"
        }
    }
}

struct WeeklyProgressChart: View {
    @EnvironmentObject var activityManager: ActivityManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Weekly Progress")
                .font(.title3)
                .fontWeight(.semibold)
            
            if #available(iOS 16.0, *) {
                Chart(recentScores) { score in
                    LineMark(
                        x: .value("Day", score.date, unit: .day),
                        y: .value("Score", score.score)
                    )
                    .foregroundStyle(.blue)
                    
                    PointMark(
                        x: .value("Day", score.date, unit: .day),
                        y: .value("Score", score.score)
                    )
                    .foregroundStyle(.blue)
                }
                .frame(height: 200)
                .chartYScale(domain: 0...10)
            } else {
                Text("Chart available in iOS 16+")
                    .foregroundColor(.secondary)
                    .frame(height: 200)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(15)
    }
    
    private var recentScores: [DailyScore] {
        let calendar = Calendar.current
        let sevenDaysAgo = calendar.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        
        return activityManager.dailyScores
            .filter { $0.date >= sevenDaysAgo }
            .sorted { $0.date < $1.date }
    }
}

struct ActivityBreakdownView: View {
    @EnvironmentObject var activityManager: ActivityManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("Today's Activities")
                .font(.title3)
                .fontWeight(.semibold)
            
            ForEach(activityManager.activities) { activity in
                HStack {
                    Circle()
                        .fill(activity.completedToday ? Color.green : Color.gray.opacity(0.3))
                        .frame(width: 12, height: 12)
                    
                    Text(activity.name)
                        .strikethrough(activity.completedToday)
                        .foregroundColor(activity.completedToday ? .secondary : .primary)
                    
                    Spacer()
                    
                    Text("\(activity.pointValue) pts")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(15)
    }
}