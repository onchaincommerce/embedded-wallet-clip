import SwiftUI

struct TestView: View {
    var body: some View {
        ZStack {
            Color.red.ignoresSafeArea()
            
            VStack(spacing: 20) {
                Text("🚨 TEST VIEW LOADED")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("APP CLIP IS WORKING")
                    .font(.title)
                    .foregroundColor(.yellow)
                
                Text("If you see this, the App Clip files are correct")
                    .font(.body)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
            }
            .padding()
        }
    }
} 