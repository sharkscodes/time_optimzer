import SwiftUI

struct SplashView: View {
    @State private var scale = 0.7
    @State private var opacity = 0.5
    
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            
            // App Icon/Logo
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 50, weight: .light))
                    .foregroundColor(.white)
            }
            .scaleEffect(scale)
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.2)) {
                    scale = 1.0
                    opacity = 1.0
                }
            }
            
            // App Name
            VStack(spacing: 10) {
                Text("Time Optimizer")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Text("Maximize your daily potential")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .opacity(opacity)
            
            Spacer()
            
            // Loading indicator
            VStack(spacing: 15) {
                ProgressView()
                    .scaleEffect(1.2)
                
                Text("Loading your activities...")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .opacity(opacity)
            
            Spacer()
        }
        .background(
            LinearGradient(
                colors: [
                    Color(.systemBackground),
                    Color(.systemGray6).opacity(0.3)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}

#Preview {
    SplashView()
}