import SwiftUI

struct AppClipContentView: View {
    @EnvironmentObject var appState: AppClipState
    
    var body: some View {
        ZStack {
            // Background gradient matching PRD design
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.black,
                    Color.black.opacity(0.9)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            switch appState.currentView {
            case .intro, .wallet:
                // Always go straight to login - NO INTRO SCREEN
                WalletFlowView()
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing),
                        removal: .move(edge: .leading)
                    ))
            case .error(let message):
                ErrorView(message: message)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: appState.currentView)
        .preferredColorScheme(.dark) // Force dark mode per PRD
    }
}

struct WalletIntroView: View {
    @EnvironmentObject var appState: AppClipState
    
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            
            // App icon/logo area
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.blue.opacity(0.8),
                                Color.purple.opacity(0.6)
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                
                Image(systemName: "wallet.pass.fill")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundColor(.white)
            }
            .shadow(color: .blue.opacity(0.3), radius: 20, x: 0, y: 10)
            
            VStack(spacing: 16) {
                Text("Embedded Wallet")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Secure email authentication\nNo seed phrases. No complexity.")
                    .font(.body)
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            
            Spacer()
            
            VStack(spacing: 16) {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        appState.currentView = .wallet
                    }
                }) {
                    HStack {
                        Text("Continue")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        Image(systemName: "arrow.right")
                            .font(.headline)
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.white)
                    )
                }
                .shadow(color: .white.opacity(0.2), radius: 10, x: 0, y: 5)
                
                // Campaign info if launched from URL
                if appState.launchedFromURL {
                    if let campaign = appState.launchParams["camp"] {
                        Text("Campaign: \(campaign)")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.6))
                    }
                }
            }
            .padding(.bottom, 32)
        }
        .padding(24)
        .onAppear {
            // Track intro view for analytics
            print("📊 intro_view")
        }
    }
}

struct ErrorView: View {
    let message: String
    @EnvironmentObject var appState: AppClipState
    
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48))
                .foregroundColor(.red)
            
            Text("Something went wrong")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.white)
            
            Text(message)
                .font(.body)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
            
            Button("Try Again") {
                withAnimation {
                    appState.currentView = .intro
                }
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
    }
}

// PrimaryButtonStyle removed - using the one from WalletFlowView

#Preview {
    AppClipContentView()
        .environmentObject(AppClipState())
} 