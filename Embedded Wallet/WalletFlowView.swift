import SwiftUI
import WebKit

// MARK: - App Clip State Types
class AppClipState: ObservableObject {
    @Published var launchParams: [String: String] = [:]
    @Published var launchedFromURL: Bool = false
    @Published var currentView: AppClipView = .wallet
    @Published var walletReady: Bool = false
    @Published var userInfo: WalletUserInfo?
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

struct WalletFlowView: View {
    @EnvironmentObject var appState: AppClipState
    @State private var selectedAuthMethod: AuthMethod = .email
    @State private var emailInput: String = ""
    @State private var phoneInput: String = ""
    @State private var otpInput: String = ""
    @State private var currentStep: AuthStep = .methodSelection
    @State private var isLoading: Bool = false
    @State private var errorMessage: String = ""
    @State private var flowId: String = ""
    @State private var cdpWebView: WKWebView?
    
    enum AuthMethod: String, CaseIterable {
        case email = "Email"
        case sms = "SMS"
    }
    
    enum AuthStep {
        case methodSelection
        case otpEntry
        case success
    }
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.black,
                    Color.black.opacity(0.9)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 40) {
                // Modern Header
                VStack(spacing: 20) {
                    ZStack {
                        // Modern gradient circle with shadow
                        Circle()
                            .fill(
                                LinearGradient(
                                    gradient: Gradient(colors: [
                                        Color(red: 0.2, green: 0.6, blue: 1.0),
                                        Color(red: 0.4, green: 0.2, blue: 0.9)
                                    ]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 72, height: 72)
                            .shadow(color: Color.blue.opacity(0.3), radius: 20, x: 0, y: 8)
                        
                        Image(systemName: "creditcard.and.123")
                            .font(.system(size: 28, weight: .medium))
                            .foregroundColor(.white)
                    }
                    
                    VStack(spacing: 8) {
                        Text("Secure Wallet")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        
                        Text("Enter your details to continue")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white.opacity(0.7))
                    }
                }
                
                // Show wallet if user is authenticated and wallet is ready
                if appState.walletReady, let userInfo = appState.userInfo {
                    WalletDisplayView(userInfo: userInfo, onSignOut: signOutUser)
                }
                // Show login UI when not authenticated
                else {
                    // Show sign out option if user is already authenticated and we got an error
                    if !errorMessage.isEmpty && errorMessage.contains("already authenticated") {
                        VStack(spacing: 24) {
                            Text("You're already signed in")
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            Text("Sign out to log in with a different account or continue to your wallet")
                                .font(.body)
                                .foregroundColor(.white.opacity(0.8))
                                .multilineTextAlignment(.center)
                            
                            HStack(spacing: 16) {
                                Button("Sign Out") {
                                    signOutUser()
                                }
                                .foregroundColor(.white)
                                .frame(height: 44)
                                .frame(maxWidth: .infinity)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.white.opacity(0.3), lineWidth: 1)
                                )
                                .disabled(isLoading)
                                
                                Button("Continue to Wallet") {
                                    checkAuthenticationStatus()
                                }
                                .foregroundColor(.black)
                                .frame(height: 44)
                                .frame(maxWidth: .infinity)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.white)
                                )
                                .disabled(isLoading)
                            }
                            
                            if isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .foregroundColor(.white)
                            }
                        }
                    }
                    
                    // Auth Method Selection
                    else if currentStep == .methodSelection {
                        VStack(spacing: 28) {
                            // Modern Method selector
                            VStack(spacing: 16) {
                                Text("Choose authentication method")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundColor(.white.opacity(0.8))
                                
                                HStack(spacing: 0) {
                                    ForEach(AuthMethod.allCases, id: \.self) { method in
                                        Button(action: {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                                selectedAuthMethod = method
                                            }
                                        }) {
                                            HStack(spacing: 8) {
                                                Image(systemName: method == .email ? "envelope.fill" : "phone.fill")
                                                    .font(.system(size: 14, weight: .medium))
                                                Text(method.rawValue)
                                                    .font(.system(size: 16, weight: .semibold))
                                            }
                                            .foregroundColor(selectedAuthMethod == method ? .black : .white.opacity(0.9))
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 52)
                                            .background(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .fill(selectedAuthMethod == method ? 
                                                          Color.white : Color.white.opacity(0.05))
                                                    .shadow(color: selectedAuthMethod == method ? 
                                                           Color.black.opacity(0.1) : Color.clear, 
                                                           radius: 4, x: 0, y: 2)
                                            )
                                        }
                                    }
                                }
                                .padding(6)
                                .background(
                                    RoundedRectangle(cornerRadius: 18)
                                        .fill(Color.white.opacity(0.08))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18)
                                                .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                        )
                                )
                            }
                            
                            // Modern Input field
                            VStack(spacing: 20) {
                                VStack(spacing: 12) {
                                    HStack {
                                        Text(selectedAuthMethod == .email ? "Email Address" : "Phone Number")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.white.opacity(0.8))
                                        Spacer()
                                    }
                                    
                                    if selectedAuthMethod == .email {
                                        TextField("name@example.com", text: $emailInput)
                                            .textFieldStyle(ModernTextFieldStyle())
                                            .keyboardType(.emailAddress)
                                            .autocapitalization(.none)
                                            .textContentType(.emailAddress)
                                    } else {
                                        TextField("(555) 123-4567", text: $phoneInput)
                                            .textFieldStyle(ModernTextFieldStyle())
                                            .keyboardType(.phonePad)
                                            .textContentType(.telephoneNumber)
                                            .onChange(of: phoneInput) { _, newValue in
                                                // Format phone number as user types
                                                let digits = newValue.filter { $0.isNumber }
                                                if digits.count <= 10 {
                                                    phoneInput = formatPhoneNumber(digits)
                                                }
                                            }
                                    }
                                }
                                
                                Button(action: sendCode) {
                                    HStack(spacing: 12) {
                                        if isLoading {
                                            ProgressView()
                                                .scaleEffect(0.9)
                                                .tint(.black)
                                        }
                                        
                                        Text("Send Verification Code")
                                            .font(.system(size: 17, weight: .semibold))
                                        
                                        if !isLoading {
                                            Image(systemName: "arrow.right")
                                                .font(.system(size: 16, weight: .medium))
                                        }
                                    }
                                    .foregroundColor(.black)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 56)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16)
                                            .fill(
                                                LinearGradient(
                                                    gradient: Gradient(colors: [
                                                        Color.white,
                                                        Color.white.opacity(0.95)
                                                    ]),
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                            .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
                                    )
                                }
                                .disabled(isLoading || inputText.isEmpty)
                                .opacity(isLoading || inputText.isEmpty ? 0.6 : 1.0)
                                .scaleEffect(isLoading || inputText.isEmpty ? 0.98 : 1.0)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isLoading)
                            }
                        }
                    }
                    
                    // Modern OTP Entry
                    if currentStep == .otpEntry {
                        VStack(spacing: 32) {
                            VStack(spacing: 16) {
                                Image(systemName: selectedAuthMethod == .email ? "envelope.badge.checkmark" : "phone.badge.checkmark")
                                    .font(.system(size: 48, weight: .light))
                                    .foregroundColor(Color(red: 0.2, green: 0.6, blue: 1.0))
                                
                                Text("Verification Code")
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                
                                Text("Enter the 6-digit code sent to your \(selectedAuthMethod.rawValue.lowercased())")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(.white.opacity(0.7))
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                            }
                            
                            VStack(spacing: 20) {
                                // Modern OTP Input
                                TextField("••••••", text: $otpInput)
                                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white)
                                    .multilineTextAlignment(.center)
                                    .keyboardType(.numberPad)
                                    .textContentType(.oneTimeCode)
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 20)
                                    .background(
                                        RoundedRectangle(cornerRadius: 18)
                                            .fill(Color.white.opacity(0.08))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 18)
                                                    .stroke(
                                                        LinearGradient(
                                                            gradient: Gradient(colors: [
                                                                Color.blue.opacity(0.3),
                                                                Color.purple.opacity(0.2)
                                                            ]),
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        ),
                                                        lineWidth: 2
                                                    )
                                            )
                                            .shadow(color: Color.blue.opacity(0.1), radius: 12, x: 0, y: 4)
                                    )
                                    .onChange(of: otpInput) { _, newValue in
                                        // Limit to 6 digits and auto-verify
                                        let filtered = String(newValue.prefix(6).filter { $0.isNumber })
                                        if filtered != otpInput {
                                            otpInput = filtered
                                        }
                                        
                                        if filtered.count == 6 && !isLoading {
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                                verifyCode()
                                            }
                                        }
                                    }
                                
                                // Progress indicator
                                HStack(spacing: 8) {
                                    ForEach(0..<6, id: \.self) { index in
                                        Circle()
                                            .fill(index < otpInput.count ? Color.blue : Color.white.opacity(0.3))
                                            .frame(width: 8, height: 8)
                                            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: otpInput.count)
                                    }
                                }
                            }
                            
                            HStack(spacing: 16) {
                                Button("Back") {
                                    currentStep = .methodSelection
                                    otpInput = ""
                                    errorMessage = ""
                                }
                                .foregroundColor(.white.opacity(0.7))
                                
                                Spacer()
                                
                                Button(action: verifyCode) {
                                    HStack {
                                        if isLoading {
                                            ProgressView()
                                                .scaleEffect(0.8)
                                                .foregroundColor(.black)
                                        }
                                        Text("Verify")
                                            .font(.headline)
                                            .fontWeight(.semibold)
                                    }
                                    .foregroundColor(.black)
                                    .frame(width: 120, height: 44)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color.white)
                                    )
                                }
                                .disabled(isLoading || otpInput.count != 6)
                                .opacity(isLoading || otpInput.count != 6 ? 0.6 : 1.0)
                            }
                        }
                    }
                    
                    // Success State
                    if currentStep == .success {
                        VStack(spacing: 24) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 64))
                                .foregroundColor(.green)
                            
                            Text("Wallet Ready!")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                            
                            Text("Your embedded wallet has been created successfully.")
                                .font(.body)
                                .foregroundColor(.white.opacity(0.8))
                                .multilineTextAlignment(.center)
                            
                            Button("Continue") {
                                // Navigate to wallet interface
                                appState.walletReady = true
                            }
                            .buttonStyle(PrimaryButtonStyle())
                        }
                    }
                    
                    // Error message for login UI
                    if !errorMessage.isEmpty {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.red.opacity(0.1))
                            )
                    }
                } // End of login UI else block
                
                Spacer()
            }
            .padding(24)
        }
        .onAppear {
            print("📊 Native wallet flow appeared")
            initializeCDP()
        }
    }
    
    private var inputText: String {
        selectedAuthMethod == .email ? emailInput : phoneInput
    }
    
    private func sendCode() {
        guard !inputText.isEmpty else { return }
        
        isLoading = true
        errorMessage = ""
        
        print("📧 Sending \(selectedAuthMethod.rawValue) code to: \(inputText)")
        
        // Call real CDP API
        if selectedAuthMethod == .email {
            sendEmailOTP()
        } else {
            sendSMSOTP()
        }
    }
    
    private func verifyCode() {
        guard otpInput.count == 6 else { return }
        guard !flowId.isEmpty else {
            errorMessage = "Session expired. Please request a new code."
            return
        }
        
        isLoading = true
        errorMessage = ""
        
        print("🔐 Verifying OTP: \(otpInput)")
        
        // Call real CDP API
        if selectedAuthMethod == .email {
            verifyEmailOTP()
        } else {
            verifySMSOTP()
        }
    }
}



struct CustomTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white.opacity(0.1))
            )
            .foregroundColor(.white)
            .font(.system(size: 16))
    }
}

struct ModernTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .font(.system(size: 17, weight: .medium))
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(
                                LinearGradient(
                                    gradient: Gradient(colors: [
                                        Color.white.opacity(0.2),
                                        Color.white.opacity(0.05)
                                    ]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
    }
}

struct WalletDisplayView: View {
    let userInfo: WalletUserInfo
    let onSignOut: () -> Void
    
    var body: some View {
        VStack(spacing: 36) {
            // Success Header
            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color.green,
                                    Color.green.opacity(0.8)
                                ]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 80, height: 80)
                        .shadow(color: Color.green.opacity(0.3), radius: 20, x: 0, y: 8)
                    
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 40, weight: .medium))
                        .foregroundColor(.white)
                }
                
                VStack(spacing: 8) {
                    Text("Wallet Ready!")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text("Your secure wallet is now active")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                }
            }
            
            // Modern Wallet Info Card
            VStack(spacing: 24) {
                // Address Section
                VStack(spacing: 16) {
                    HStack {
                        Image(systemName: "link.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(Color(red: 0.2, green: 0.6, blue: 1.0))
                        
                        Text("Wallet Address")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                        
                        Spacer()
                        
                        Button(action: copyAddress) {
                            Image(systemName: "doc.on.doc")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                    
                    Text(formatAddress(userInfo.primaryEvmAddress))
                        .font(.system(size: 18, weight: .medium, design: .monospaced))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.white.opacity(0.08))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                )
                        )
                }
                
                // User Info
                if let email = userInfo.email {
                    HStack {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(Color(red: 0.2, green: 0.6, blue: 1.0))
                        
                        Text(email)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))
                        
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white.opacity(0.05))
                    )
                }
            }
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white.opacity(0.03))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(
                                LinearGradient(
                                    gradient: Gradient(colors: [
                                        Color.white.opacity(0.15),
                                        Color.white.opacity(0.05)
                                    ]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
            
            // Modern Action Button
            Button("Sign Out") {
                onSignOut()
            }
            .font(.system(size: 17, weight: .semibold))
            .foregroundColor(.white.opacity(0.9))
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.white.opacity(0.05))
                    )
            )
        }
    }
    
    private func copyAddress() {
        UIPasteboard.general.string = userInfo.primaryEvmAddress
        // Could add haptic feedback here
    }
    
    private func formatAddress(_ address: String) -> String {
        if address.count > 10 {
            return "\(address.prefix(6))...\(address.suffix(4))"
        }
        return address
    }
}

// MARK: - CDP API Integration
extension WalletFlowView {
    
    private func initializeCDP() {
        print("🔧 Initializing CDP...")
        
        // Create a hidden WebView to run CDP Core SDK
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.limitsNavigationsToAppBoundDomains = false
        
        // Add message handler for CDP communication
        configuration.userContentController.add(CDPMessageHandler(parentCallback: handleCDPMessage), name: "native")
        
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.isHidden = true
        self.cdpWebView = webView
        
        // Load our CDP-enabled page
        guard let url = URL(string: "https://embedded-wallet-two.vercel.app/?projectId=457976ad-1669-44b0-b45c-bd49357c336d&native=true") else {
            print("❌ Invalid CDP URL")
            return
        }
        
        webView.load(URLRequest(url: url))
        
        // Check authentication status after a delay to let CDP load
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            self.checkAuthenticationStatus()
        }
        
        print("✅ CDP WebView initialized")
    }
    
    private func checkAuthenticationStatus() {
        guard let webView = cdpWebView else {
            print("❌ WebView not initialized for auth check")
            return
        }
        
        let js = """
        (async function() {
            try {
                // Wait for CDP functions to be available
                let retries = 0;
                while ((typeof isSignedIn === 'undefined' || typeof getCurrentUser === 'undefined') && retries < 10) {
                    console.log('Waiting for CDP auth check functions to load...', retries);
                    await new Promise(resolve => setTimeout(resolve, 500));
                    retries++;
                }
                
                if (typeof isSignedIn === 'undefined' || typeof getCurrentUser === 'undefined') {
                    console.log('CDP auth functions not available');
                    return;
                }
                
                console.log('🔍 Checking authentication status...');
                const signedIn = await isSignedIn();
                console.log('📊 User signed in status:', signedIn);
                
                if (signedIn) {
                    const user = await getCurrentUser();
                    console.log('👤 Current user:', user);
                    
                    window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                        type: 'auth_status',
                        isSignedIn: true,
                        user: user
                    }));
                } else {
                    window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                        type: 'auth_status',
                        isSignedIn: false
                    }));
                }
            } catch (error) {
                console.error('❌ Auth check error:', error);
                window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                    type: 'auth_status',
                    isSignedIn: false,
                    error: error.message
                }));
            }
        })();
        """
        
        webView.evaluateJavaScript(js) { result, error in
            if let error = error {
                print("❌ Auth check JavaScript error: \(error)")
            }
        }
    }
    
    private func signOutUser() {
        guard let webView = cdpWebView else {
            print("❌ WebView not initialized for sign out")
            return
        }
        
        isLoading = true
        
        let js = """
        (async function() {
            try {
                // Wait for CDP functions to be available
                let retries = 0;
                while (typeof signOut === 'undefined' && retries < 10) {
                    console.log('Waiting for CDP signOut function to load...', retries);
                    await new Promise(resolve => setTimeout(resolve, 500));
                    retries++;
                }
                
                if (typeof signOut === 'undefined') {
                    throw new Error('CDP signOut function not available');
                }
                
                console.log('🔓 Signing out user...');
                await signOut();
                console.log('✅ User signed out successfully');
                
                window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                    type: 'signed_out',
                    success: true
                }));
            } catch (error) {
                console.error('❌ Sign out error:', error);
                window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                    type: 'signout_error',
                    message: error.message
                }));
            }
        })();
        """
        
        webView.evaluateJavaScript(js) { result, error in
            if let error = error {
                print("❌ Sign out JavaScript error: \(error)")
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.errorMessage = "Failed to sign out"
                }
            }
        }
    }
    
    private func sendEmailOTP() {
        guard let webView = cdpWebView else {
            errorMessage = "SDK not initialized"
            isLoading = false
            return
        }
        
        let js = """
        (async function() {
            try {
                // Wait for CDP functions to be available
                let retries = 0;
                while (typeof signInWithEmail === 'undefined' && retries < 10) {
                    console.log('Waiting for CDP functions to load...', retries);
                    await new Promise(resolve => setTimeout(resolve, 500));
                    retries++;
                }
                
                if (typeof signInWithEmail === 'undefined') {
                    throw new Error('CDP SDK not loaded after 5 seconds');
                }
                
                console.log('📧 Sending email OTP to: \(emailInput)');
                const result = await signInWithEmail({ email: '\(emailInput)' });
                console.log('✅ Email OTP result:', result);
                window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                    type: 'otp_sent',
                    flowId: result.flowId,
                    method: 'email'
                }));
            } catch (error) {
                console.error('❌ Email OTP error:', error);
                window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                    type: 'otp_error',
                    message: error.message
                }));
            }
        })();
        """
        
        webView.evaluateJavaScript(js) { result, error in
            if let error = error {
                print("❌ JavaScript error: \(error)")
                // Don't show error immediately - wait for CDP response
            }
        }
    }
    
    private func sendSMSOTP() {
        guard let webView = cdpWebView else {
            errorMessage = "SDK not initialized"
            isLoading = false
            return
        }
        
        let js = """
        (async function() {
            try {
                // Wait for CDP functions to be available
                let retries = 0;
                while (typeof signInWithSms === 'undefined' && retries < 10) {
                    console.log('Waiting for CDP SMS functions to load...', retries);
                    await new Promise(resolve => setTimeout(resolve, 500));
                    retries++;
                }
                
                if (typeof signInWithSms === 'undefined') {
                    throw new Error('CDP SMS SDK not loaded after 5 seconds');
                }
                
                // Format phone number for US (SMS is US-only)
                let phoneNumber = '\(phoneInput)';
                // Remove any non-digits
                phoneNumber = phoneNumber.replace(/[^0-9]/g, '');
                // Add +1 if not present and it's 10 digits
                if (phoneNumber.length === 10) {
                    phoneNumber = '+1' + phoneNumber;
                } else if (phoneNumber.length === 11 && phoneNumber.startsWith('1')) {
                    phoneNumber = '+' + phoneNumber;
                } else if (!phoneNumber.startsWith('+1')) {
                    phoneNumber = '+1' + phoneNumber;
                }
                
                console.log('📱 Sending SMS OTP to formatted number:', phoneNumber);
                const result = await signInWithSms({ phoneNumber: phoneNumber });
                console.log('✅ SMS OTP result:', result);
                window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                    type: 'otp_sent',
                    flowId: result.flowId,
                    method: 'sms'
                }));
            } catch (error) {
                console.error('❌ SMS OTP error:', error);
                window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                    type: 'otp_error',
                    message: error.message || 'Invalid phone number format. Please use a US phone number.'
                }));
            }
        })();
        """
        
        webView.evaluateJavaScript(js) { result, error in
            if let error = error {
                print("❌ JavaScript error: \(error)")
                // Don't show error immediately - wait for CDP response
            }
        }
    }
    
    private func verifyEmailOTP() {
        guard let webView = cdpWebView else {
            errorMessage = "SDK not initialized"
            isLoading = false
            return
        }
        
        let js = """
        (async function() {
            try {
                // Wait for CDP functions to be available
                let retries = 0;
                while (typeof verifyEmailOTP === 'undefined' && retries < 10) {
                    console.log('Waiting for CDP verify email functions to load...', retries);
                    await new Promise(resolve => setTimeout(resolve, 500));
                    retries++;
                }
                
                if (typeof verifyEmailOTP === 'undefined') {
                    throw new Error('CDP email verify SDK not loaded after 5 seconds');
                }
                
                console.log('🔐 Verifying email OTP: \(otpInput)');
                const result = await verifyEmailOTP({ 
                    flowId: '\(flowId)', 
                    otp: '\(otpInput)' 
                });
                console.log('✅ Email verification result:', result);
                window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                    type: 'otp_verified',
                    user: result.user,
                    isNewUser: result.isNewUser
                }));
            } catch (error) {
                console.error('❌ Email verification error:', error);
                window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                    type: 'otp_error',
                    message: error.message || 'Email verification failed'
                }));
            }
        })();
        """
        
        webView.evaluateJavaScript(js) { result, error in
            if let error = error {
                print("❌ JavaScript error: \(error)")
                // Don't show error immediately - wait for CDP response
            }
        }
    }
    
    private func verifySMSOTP() {
        guard let webView = cdpWebView else {
            errorMessage = "SDK not initialized"
            isLoading = false
            return
        }
        
        let js = """
        (async function() {
            try {
                // Wait for CDP functions to be available
                let retries = 0;
                while (typeof verifySmsOTP === 'undefined' && retries < 10) {
                    console.log('Waiting for CDP verify SMS functions to load...', retries);
                    await new Promise(resolve => setTimeout(resolve, 500));
                    retries++;
                }
                
                if (typeof verifySmsOTP === 'undefined') {
                    throw new Error('CDP SMS verify SDK not loaded after 5 seconds');
                }
                
                console.log('🔐 Verifying SMS OTP: \(otpInput)');
                const result = await verifySmsOTP({ 
                    flowId: '\(flowId)', 
                    otp: '\(otpInput)' 
                });
                console.log('✅ SMS verification result:', result);
                window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                    type: 'otp_verified',
                    user: result.user,
                    isNewUser: result.isNewUser
                }));
            } catch (error) {
                console.error('❌ SMS verification error:', error);
                window.webkit.messageHandlers.native?.postMessage(JSON.stringify({
                    type: 'otp_error',
                    message: error.message || 'SMS verification failed'
                }));
            }
        })();
        """
        
        webView.evaluateJavaScript(js) { result, error in
            if let error = error {
                print("❌ JavaScript error: \(error)")
                // Don't show error immediately - wait for CDP response
            }
        }
    }
    
    private func formatPhoneNumber(_ digits: String) -> String {
        let mask = "(XXX) XXX-XXXX"
        var result = ""
        var index = digits.startIndex
        
        for ch in mask where index < digits.endIndex {
            if ch == "X" {
                result.append(digits[index])
                index = digits.index(after: index)
            } else {
                result.append(ch)
            }
        }
        
        return result
    }
}

class CDPMessageHandler: NSObject, WKScriptMessageHandler {
    var parentCallback: ((String, [String: Any]) -> Void)?
    
    init(parentCallback: @escaping (String, [String: Any]) -> Void) {
        self.parentCallback = parentCallback
    }
    
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "native",
              let messageBody = message.body as? String,
              let data = messageBody.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
              let type = json["type"] as? String else {
            return
        }
        
        DispatchQueue.main.async {
            self.parentCallback?(type, json)
        }
    }
}

extension WalletFlowView {
    func handleCDPMessage(type: String, data: [String: Any]) {
        switch type {
        case "auth_status":
            let isSignedIn = data["isSignedIn"] as? Bool ?? false
            print("🔍 Auth status check: isSignedIn = \(isSignedIn)")
            
            if isSignedIn {
                // User is already authenticated, go to wallet
                if let user = data["user"] as? [String: Any],
                   let userId = user["userId"] as? String {
                    
                    let primaryAddress = (user["evmAccounts"] as? [String])?.first ?? "No address"
                    
                    self.appState.userInfo = WalletUserInfo(
                        userId: userId,
                        primaryEvmAddress: primaryAddress,
                        email: user["email"] as? String,
                        accessToken: "existing_session"
                    )
                    
                    print("🔄 User already authenticated, going to wallet")
                    self.appState.currentView = .wallet
                    self.appState.walletReady = true
                }
            }
            // If not signed in, stay on login screen (no action needed)
            
        case "otp_sent":
            if let flowId = data["flowId"] as? String {
                self.flowId = flowId
                self.isLoading = false
                self.currentStep = .otpEntry
                print("✅ OTP sent, flowId: \(flowId)")
            }
            
        case "otp_verified":
            if let user = data["user"] as? [String: Any],
               let userId = user["userId"] as? String {
                
                let primaryAddress = (user["evmAccounts"] as? [String])?.first ?? "No address"
                let email = selectedAuthMethod == .email ? emailInput : nil
                
                self.appState.userInfo = WalletUserInfo(
                    userId: userId,
                    primaryEvmAddress: primaryAddress,
                    email: email,
                    accessToken: "verified"
                )
                
                self.isLoading = false
                
                // Go directly to wallet view instead of success screen
                print("🔄 Transitioning to wallet view for user: \(userId)")
                self.appState.currentView = .wallet
                self.appState.walletReady = true
                print("✅ OTP verified successfully for user: \(userId)")
                print("📊 App state updated - currentView: .wallet, walletReady: true")
            }
            
        case "signed_out":
            print("✅ User signed out successfully")
            self.isLoading = false
            self.errorMessage = ""
            self.currentStep = .methodSelection
            self.emailInput = ""
            self.phoneInput = ""
            self.otpInput = ""
            self.flowId = ""
            
            // Clear app state
            self.appState.userInfo = nil
            self.appState.walletReady = false
            self.appState.currentView = .wallet // Stay in wallet view to show login screen
            
        case "signout_error":
            let errorMsg = data["message"] as? String ?? "Failed to sign out"
            self.errorMessage = errorMsg
            self.isLoading = false
            print("❌ Sign out error: \(errorMsg)")
            
        case "otp_error":
            let errorMsg = data["message"] as? String ?? "Unknown error"
            self.errorMessage = errorMsg
            self.isLoading = false
            print("❌ CDP Error: \(errorMsg)")
            
        default:
            print("Unknown CDP message type: \(type)")
        }
    }
}

// MARK: - Button Styles
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.blue)
                    .opacity(configuration.isPressed ? 0.8 : 1.0)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
} 