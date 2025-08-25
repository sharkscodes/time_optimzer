import SwiftUI

struct AppIconGenerator: View {
    let size: CGFloat
    
    var body: some View {
        ZStack {
            // Background gradient
            RoundedRectangle(cornerRadius: size * 0.2)
                .fill(LinearGradient(
                    colors: [
                        Color(red: 0.2, green: 0.6, blue: 1.0),
                        Color(red: 0.4, green: 0.2, blue: 0.8)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
            
            // Main icon - clock with optimization arrow
            VStack(spacing: size * 0.05) {
                // Clock face
                ZStack {
                    Circle()
                        .stroke(Color.white, lineWidth: size * 0.03)
                        .frame(width: size * 0.5, height: size * 0.5)
                    
                    // Clock hands
                    VStack {
                        Rectangle()
                            .fill(Color.white)
                            .frame(width: size * 0.01, height: size * 0.15)
                            .offset(y: -size * 0.075)
                        
                        Spacer()
                    }
                    .frame(width: size * 0.5, height: size * 0.5)
                    .rotationEffect(.degrees(-90))
                    
                    VStack {
                        Rectangle()
                            .fill(Color.white)
                            .frame(width: size * 0.015, height: size * 0.1)
                            .offset(y: -size * 0.05)
                        
                        Spacer()
                    }
                    .frame(width: size * 0.5, height: size * 0.5)
                    .rotationEffect(.degrees(45))
                    
                    // Center dot
                    Circle()
                        .fill(Color.white)
                        .frame(width: size * 0.03, height: size * 0.03)
                }
                
                // Optimization arrow
                Image(systemName: "arrow.up.right")
                    .font(.system(size: size * 0.15, weight: .bold))
                    .foregroundColor(.white)
            }
        }
        .frame(width: size, height: size)
    }
}

#Preview {
    VStack(spacing: 20) {
        AppIconGenerator(size: 120)
        AppIconGenerator(size: 80)
        AppIconGenerator(size: 60)
    }
    .padding()
}