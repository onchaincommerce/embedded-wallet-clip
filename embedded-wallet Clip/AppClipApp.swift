import SwiftUI

@main
struct AppClipApp: App {
    @StateObject private var appState = AppClipState()
    
    var body: some Scene {
        WindowGroup {
            AppClipContentView()
                .environmentObject(appState)
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { userActivity in
                    handleUniversalLink(userActivity)
                }
        }
    }
    
    private func handleUniversalLink(_ userActivity: NSUserActivity) {
        guard let url = userActivity.webpageURL else { return }
        
        // Parse URL parameters (campaign, ref, intent, etc.)
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let queryItems = components?.queryItems ?? []
        
        var params: [String: String] = [:]
        for item in queryItems {
            params[item.name] = item.value
        }
        
        // Store launch parameters for analytics and routing
        appState.launchParams = params
        appState.launchedFromURL = true
        
        print("🔗 App Clip launched from URL: \(url)")
        print("📋 Launch params: \(params)")
    }
}

class AppClipState: ObservableObject {
    @Published var launchParams: [String: String] = [:]
    @Published var launchedFromURL: Bool = false
    @Published var currentView: AppClipView = .wallet  // Start directly with wallet auth
    @Published var walletReady: Bool = false
    @Published var userInfo: WalletUserInfo?
    
    init() {
        // Force start with wallet view - NO INTRO SCREEN EVER
        currentView = .wallet
    }
}

struct WalletUserInfo {
    let userId: String
    let primaryEvmAddress: String
    let email: String?
    let accessToken: String
}

enum AppClipView: Equatable {
    case intro
    case wallet
    case error(String)
} 