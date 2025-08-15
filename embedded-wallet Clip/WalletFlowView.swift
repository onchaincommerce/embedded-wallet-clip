import SwiftUI
import WebKit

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
        VStack {
            Spacer() // Center content vertically
            
            VStack(spacing: 32) {
                // Minimal header - just auth methods
                VStack(spacing: 20) {
                    // No title, no icon - just the auth buttons
                }
                
                if appState.walletReady && appState.userInfo != nil {
                    WalletDisplayView(
                        userInfo: appState.userInfo!,
                        onSignOut: {
                            print("🚪 Sign out requested")
                            signOutUser()
                        }
                    )
                } else {
                    // Login UI
                    VStack(spacing: 24) {
                        if currentStep == .methodSelection {
                            // Auth method selection
                            VStack(spacing: 16) {
                                HStack(spacing: 12) {
                                    ForEach(AuthMethod.allCases, id: \.self) { method in
                                        Button(action: {
                                            withAnimation(.easeInOut(duration: 0.2)) {
                                                selectedAuthMethod = method
                                            }
                                        }) {
                                            Text(method.rawValue)
                                                .font(.system(size: 15, weight: .semibold))
                                                .foregroundColor(selectedAuthMethod == method ? .white : Color.primary.opacity(0.7))
                                                .padding(.horizontal, 24)
                                                .padding(.vertical, 14)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 12)
                                                        .fill(selectedAuthMethod == method ? 
                                                            LinearGradient(
                                                                gradient: Gradient(colors: [
                                                                    Color(red: 0.4, green: 0.49, blue: 0.92),
                                                                    Color(red: 0.46, green: 0.29, blue: 0.64)
                                                                ]),
                                                                startPoint: .leading,
                                                                endPoint: .trailing
                                                            ) : 
                                                            LinearGradient(
                                                                gradient: Gradient(colors: [Color.white.opacity(0.6)]),
                                                                startPoint: .leading,
                                                                endPoint: .trailing
                                                            )
                                                        )
                                                        .animation(.easeInOut(duration: 0.3), value: selectedAuthMethod)
                                                )
                                        }
                                    }
                                }
                                
                                // Input field
                                if selectedAuthMethod == .email {
                                    TextField("Enter your email", text: $emailInput)
                                        .textFieldStyle(CustomTextFieldStyle())
                                        .keyboardType(.emailAddress)
                                        .autocapitalization(.none)
                                        .autocorrectionDisabled()
                                        .onChange(of: emailInput) { newValue in
                                            // Auto-send when email ends with .com
                                            if newValue.hasSuffix(".com") && !isLoading {
                                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                                    sendCode()
                                                }
                                            }
                                        }
                                } else {
                                    TextField("Enter your phone number", text: $phoneInput)
                                        .textFieldStyle(CustomTextFieldStyle())
                                        .keyboardType(.phonePad)
                                        .onChange(of: phoneInput) { newValue in
                                            // Format and auto-send when 10 digits entered
                                            let digits = newValue.filter { $0.isNumber }
                                            if digits.count <= 10 {
                                                phoneInput = digits
                                            }
                                            if digits.count == 10 && !isLoading {
                                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                                    sendCode()
                                                }
                                            }
                                        }
                                }
                                
                                Button(action: sendCode) {
                                    HStack {
                                        if isLoading {
                                            ProgressView()
                                                .scaleEffect(0.8)
                                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        }
                                        Text("Send Code")
                                            .fontWeight(.semibold)
                                    }
                                }
                                .buttonStyle(PrimaryButtonStyle())
                                .disabled(isLoading || inputText.isEmpty)
                            }
                        } else if currentStep == .otpEntry {
                            // OTP entry
                            VStack(spacing: 16) {
                                Text("Enter the code sent to your \(selectedAuthMethod.rawValue.lowercased())")
                                    .font(.subheadline)
                                    .foregroundColor(.white.opacity(0.8))
                                    .multilineTextAlignment(.center)
                                
                                TextField("Enter 6-digit code", text: $otpInput)
                                    .textFieldStyle(CustomTextFieldStyle())
                                    .keyboardType(.numberPad)
                                    .onChange(of: otpInput) { newValue in
                                        // Limit to 6 digits and auto-verify
                                        let filtered = String(newValue.prefix(6).filter { $0.isNumber })
                                        if filtered != newValue {
                                            otpInput = filtered
                                        }
                                        
                                        // Auto-verify when 6 digits entered
                                        if filtered.count == 6 && !isLoading {
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                                verifyCode()
                                            }
                                        }
                                    }
                                
                                Button(action: verifyCode) {
                                    HStack {
                                        if isLoading {
                                            ProgressView()
                                                .scaleEffect(0.8)
                                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        }
                                        Text("Verify")
                                            .fontWeight(.semibold)
                                    }
                                }
                                .buttonStyle(PrimaryButtonStyle())
                                .disabled(isLoading || otpInput.count != 6)
                                
                                Button("Back") {
                                    handleBack()
                                }
                                .foregroundColor(.white.opacity(0.7))
                            }
                        } else if currentStep == .success {
                            VStack(spacing: 16) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(.green)
                                
                                Text("Authentication Successful!")
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                
                                Text("Your wallet is ready to use")
                                    .font(.subheadline)
                                    .foregroundColor(.white.opacity(0.8))
                                    .multilineTextAlignment(.center)
                                
                                Button("Continue") {
                                    // Navigate to wallet interface
                                    appState.walletReady = true
                                }
                                .buttonStyle(PrimaryButtonStyle())
                            }
                        }
                        
                        // Show already authenticated UI if user exists but wallet not ready
                        if appState.userInfo != nil && !appState.walletReady && currentStep == .methodSelection {
                            VStack(spacing: 16) {
                                Text("You're already authenticated!")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                
                                Text("Continue to your wallet or sign out to use a different account")
                                    .font(.subheadline)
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
                }
                
            }
            .padding(24)
            
            Spacer() // Center content vertically
        }
        .onAppear {
            print("📊 Native wallet flow appeared")
            print("📊 Wallet ready: \(appState.walletReady)")
            print("📊 User info: \(appState.userInfo?.userId ?? "none")")
            initializeCDP()
        }
        .onChange(of: appState.walletReady) { ready in
            print("📊 Wallet ready changed to: \(ready)")
        }
    }
    
    private var inputText: String {
        selectedAuthMethod == .email ? emailInput : phoneInput
    }
    
    private func sendCode() {
        guard !inputText.isEmpty else { return }
        
        print("🚀 Attempting to send \(selectedAuthMethod.rawValue) OTP to: \(inputText)")
        
        isLoading = true
        errorMessage = ""
        
        // Set a timeout in case the WebView doesn't respond
        DispatchQueue.main.asyncAfter(deadline: .now() + 8.0) {
            if self.isLoading {
                print("⏰ Send code timeout - checking for existing session")
                
                // Check if user is already signed in and auto-login if so
                self.checkAuthenticationStatus()
                
                // Give a moment for auth check to complete
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    if self.isLoading {
                        self.isLoading = false
                        self.errorMessage = "Please try again"
                    }
                }
            }
        }
        
        // Check if WebView is ready
        guard let webView = cdpWebView else {
            print("❌ WebView not initialized")
            isLoading = false
            errorMessage = "Initializing... Please try again in a moment."
            return
        }
        
        // First check if CDP is ready
        checkCDPReadiness { isReady in
            if isReady {
                // Check if already signed in - if so, sign out first
                self.checkIfSignedInAndHandle { canProceed in
                    if canProceed {
                        if self.selectedAuthMethod == .email {
                            self.sendEmailOTP()
                        } else {
                            self.sendSMSOTP()
                        }
                    }
                }
            } else {
                print("❌ CDP not ready, waiting longer...")
                self.isLoading = false
                self.errorMessage = "Still initializing... Please try again in a moment."
            }
        }
    }
    
    private func verifyCode() {
        guard otpInput.count == 6 else { return }
        
        isLoading = true
        errorMessage = ""
        
        print("🔐 Verifying OTP: \(otpInput)")
        
        if selectedAuthMethod == .email {
            verifyEmailOTP()
        } else {
            verifySMSOTP()
        }
    }
    
    private func handleBack() {
        withAnimation(.easeInOut(duration: 0.3)) {
            currentStep = .methodSelection
            otpInput = ""
            errorMessage = ""
        }
    }
    
    private func handleLogout() {
        signOutUser()
    }
}

// MARK: - CDP API Integration
extension WalletFlowView {
    private func checkIfSignedInAndHandle(completion: @escaping (Bool) -> Void) {
        guard let webView = cdpWebView else {
            completion(true)
            return
        }
        
        let script = """
        (function() {
            try {
                var signedIn = window.isSignedIn && window.isSignedIn();
                return signedIn;
            } catch (e) {
                return false;
            }
        })();
        """
        
        webView.evaluateJavaScript(script) { result, error in
            DispatchQueue.main.async {
                if let isSignedIn = result as? Bool, isSignedIn {
                    print("🔄 User already signed in - signing out first")
                    self.signOutUser()
                    
                    // Wait a bit for sign out to complete, then proceed
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        completion(true)
                    }
                } else {
                    print("✅ No existing session - proceeding with OTP")
                    completion(true)
                }
            }
        }
    }
    
    private func checkCDPReadiness(completion: @escaping (Bool) -> Void) {
        guard let webView = cdpWebView else {
            completion(false)
            return
        }
        
        let script = """
        (function() {
            var result = {
                emailReady: false,
                smsReady: false,
                error: null
            };
            
            try {
                result.emailReady = window.signInWithEmail && typeof window.signInWithEmail === 'function';
                result.smsReady = window.signInWithSms && typeof window.signInWithSms === 'function';
            } catch (e) {
                result.error = e.message;
            }
            
            console.log('CDP Readiness Check:', result);
            return result.emailReady && result.smsReady;
        })();
        """
        
        webView.evaluateJavaScript(script) { result, error in
            DispatchQueue.main.async {
                if let isReady = result as? Bool, isReady {
                    print("✅ CDP is ready! Both email and SMS functions available")
                    completion(true)
                } else {
                    print("⏳ CDP not ready yet. Checking individual functions...")
                    
                    // Check individual functions
                    webView.evaluateJavaScript("typeof window.signInWithEmail") { emailResult, _ in
                        webView.evaluateJavaScript("typeof window.signInWithSms") { smsResult, _ in
                            let emailType = emailResult as? String ?? "undefined"
                            let smsType = smsResult as? String ?? "undefined"
                            print("📧 signInWithEmail: \(emailType)")
                            print("📱 signInWithSms: \(smsType)")
                        }
                    }
                    
                    completion(false)
                }
            }
        }
    }
    
    private func initializeCDP() {
        print("🔧 Initializing CDP...")
        
        guard let url = URL(string: "https://embedded-wallet-8bfioj2fs-onchaincommerces-projects.vercel.app/?projectId=457976ad-1669-44b0-b45c-bd49357c336d&native=true&clip=true") else {
            print("❌ Invalid URL")
            return
        }
        
        print("🔧 Loading CDP WebView from: \(url)")
        
        let config = WKWebViewConfiguration()
        let messageHandler = CDPMessageHandler { type, data in
            DispatchQueue.main.async {
                self.handleCDPMessage(type: type, data: data)
            }
        }
        config.userContentController.add(messageHandler, name: "cdpNative")
        
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isHidden = true
        webView.navigationDelegate = WebViewDelegate()
        webView.load(URLRequest(url: url))
        
        self.cdpWebView = webView
        
        // Check authentication status after a longer delay to allow CDP to initialize
        DispatchQueue.main.asyncAfter(deadline: .now() + 15.0) {
            print("🕐 Checking CDP initialization after 15 seconds...")
            self.checkAuthenticationStatus()
        }
    }
    
    private func checkAuthenticationStatus() {
        guard let webView = cdpWebView else { return }
        
        let script = """
        (function() {
            if (window.isSignedIn && window.getCurrentUser) {
                var isSignedIn = window.isSignedIn();
                if (isSignedIn) {
                    var user = window.getCurrentUser();
                    window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                        type: 'auth_check_result',
                        data: { isSignedIn: true, user: user }
                    }));
                } else {
                    window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                        type: 'auth_check_result', 
                        data: { isSignedIn: false }
                    }));
                }
            } else {
                window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                    type: 'auth_check_result',
                    data: { isSignedIn: false, error: 'CDP not ready' }
                }));
            }
        })();
        """
        
        webView.evaluateJavaScript(script) { result, error in
            if let error = error {
                print("❌ Auth check JavaScript error: \(error)")
            }
        }
    }
    
    private func signOutUser() {
        guard let webView = cdpWebView else { return }
        
        isLoading = true
        
        let script = """
        (function() {
            var retryCount = 0;
            var maxRetries = 10;
            
            function trySignOut() {
                if (window.signOut && typeof window.signOut === 'function') {
                    try {
                        window.signOut();
                        window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                            type: 'signed_out',
                            data: { success: true }
                        }));
                    } catch (error) {
                        window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                            type: 'signout_error',
                            data: { message: error.message }
                        }));
                    }
                } else if (retryCount < maxRetries) {
                    retryCount++;
                    setTimeout(trySignOut, 500);
                } else {
                    window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                        type: 'signout_error',
                        data: { message: 'signOut function not available' }
                    }));
                }
            }
            
            trySignOut();
        })();
        """
        
        webView.evaluateJavaScript(script) { result, error in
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
        guard let webView = cdpWebView else { return }
        
        let script = """
        (function() {
            var retryCount = 0;
            var maxRetries = 10;
            
            function tryEmailOTP() {
                if (window.signInWithEmail && typeof window.signInWithEmail === 'function') {
                    window.signInWithEmail('\(emailInput)')
                        .then(function(result) {
                            console.log('✅ Email OTP started:', result);
                            window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                                type: 'otp_started',
                                data: { method: 'email', flowId: result.flowId, message: result.message }
                            }));
                        })
                        .catch(function(error) {
                            console.error('❌ Email OTP error:', error);
                            window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                                type: 'otp_error',
                                data: { message: error.message }
                            }));
                        });
                } else if (retryCount < maxRetries) {
                    retryCount++;
                    setTimeout(tryEmailOTP, 500);
                } else {
                    window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                        type: 'otp_error',
                        data: { message: 'signInWithEmail function not available' }
                    }));
                }
            }
            
            tryEmailOTP();
        })();
        """
        
        webView.evaluateJavaScript(script) { result, error in
            if let error = error {
                print("❌ Email OTP JavaScript error: \(error)")
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.errorMessage = "Failed to send code. Please try again."
                }
            } else {
                print("✅ Email OTP script executed successfully")
            }
        }
    }
    
    private func sendSMSOTP() {
        guard let webView = cdpWebView else { return }
        
        // Format phone number for US (+1)
        let formattedPhone = formatPhoneNumber(phoneInput)
        
        let script = """
        (function() {
            var retryCount = 0;
            var maxRetries = 10;
            
            function trySMSOTP() {
                if (window.signInWithSms && typeof window.signInWithSms === 'function') {
                    window.signInWithSms('\(formattedPhone)')
                        .then(function(result) {
                            console.log('✅ SMS OTP started:', result);
                            window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                                type: 'otp_started',
                                data: { method: 'sms', flowId: result.flowId, message: result.message }
                            }));
                        })
                        .catch(function(error) {
                            console.error('❌ SMS OTP error:', error);
                            window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                                type: 'otp_error',
                                data: { message: error.message }
                            }));
                        });
                } else if (retryCount < maxRetries) {
                    retryCount++;
                    setTimeout(trySMSOTP, 500);
                } else {
                    window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                        type: 'otp_error',
                        data: { message: 'signInWithSms function not available' }
                    }));
                }
            }
            
            trySMSOTP();
        })();
        """
        
        webView.evaluateJavaScript(script) { result, error in
            if let error = error {
                print("❌ SMS OTP JavaScript error: \(error)")
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.errorMessage = "Failed to send SMS code. Please try again."
                }
            } else {
                print("✅ SMS OTP script executed successfully")
            }
        }
    }
    
    private func verifyEmailOTP() {
        guard let webView = cdpWebView else { return }
        
        let script = """
        (function() {
            var retryCount = 0;
            var maxRetries = 10;
            
            function tryVerifyEmail() {
                if (window.verifyEmailOTP && typeof window.verifyEmailOTP === 'function') {
                    window.verifyEmailOTP('\(flowId)', '\(otpInput)')
                        .then(function(result) {
                            console.log('✅ Email OTP verified:', result);
                            window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                                type: 'wallet_ready',
                                data: {
                                    userId: result.user.userId,
                                    primaryEvmAddress: result.user.evmAccounts[0] || '',
                                    email: result.user.authenticationMethods?.email?.email,
                                    accessToken: 'verified'
                                }
                            }));
                        })
                        .catch(function(error) {
                            console.error('❌ Email OTP verification error:', error);
                            window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                                type: 'otp_error',
                                data: { message: error.message }
                            }));
                        });
                } else if (retryCount < maxRetries) {
                    retryCount++;
                    setTimeout(tryVerifyEmail, 500);
                } else {
                    window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                        type: 'otp_error',
                        data: { message: 'verifyEmailOTP function not available' }
                    }));
                }
            }
            
            tryVerifyEmail();
        })();
        """
        
        webView.evaluateJavaScript(script) { result, error in
            if let error = error {
                print("❌ Verify email JavaScript error: \(error)")
            }
        }
    }
    
    private func verifySMSOTP() {
        guard let webView = cdpWebView else { return }
        
        let script = """
        (function() {
            var retryCount = 0;
            var maxRetries = 10;
            
            function tryVerifySMS() {
                if (window.verifySmsOTP && typeof window.verifySmsOTP === 'function') {
                    window.verifySmsOTP('\(flowId)', '\(otpInput)')
                        .then(function(result) {
                            console.log('✅ SMS OTP verified:', result);
                            window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                                type: 'wallet_ready',
                                data: {
                                    userId: result.user.userId,
                                    primaryEvmAddress: result.user.evmAccounts[0] || '',
                                    email: result.user.authenticationMethods?.email?.email,
                                    accessToken: 'verified'
                                }
                            }));
                        })
                        .catch(function(error) {
                            console.error('❌ SMS OTP verification error:', error);
                            window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                                type: 'otp_error',
                                data: { message: error.message }
                            }));
                        });
                } else if (retryCount < maxRetries) {
                    retryCount++;
                    setTimeout(tryVerifySMS, 500);
                } else {
                    window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify({
                        type: 'otp_error',
                        data: { message: 'verifySmsOTP function not available' }
                    }));
                }
            }
            
            tryVerifySMS();
        })();
        """
        
        webView.evaluateJavaScript(script) { result, error in
            if let error = error {
                print("❌ Verify SMS JavaScript error: \(error)")
            }
        }
    }
    
    func formatPhoneNumber(_ digits: String) -> String {
        // Remove all non-digit characters
        let cleanDigits = digits.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
        
        // Add +1 for US numbers if not present
        if cleanDigits.hasPrefix("1") && cleanDigits.count == 11 {
            return "+\(cleanDigits)"
        } else if cleanDigits.count == 10 {
            return "+1\(cleanDigits)"
        } else {
            return "+1\(cleanDigits)" // Default to US format
        }
    }
    
    func handleCDPMessage(type: String, data: [String: Any]) {
        print("📥 CDP Message - Type: \(type), Data: \(data)")
        
        switch type {
        case "otp_started":
            let method = data["method"] as? String ?? "unknown"
            if let id = data["flowId"] as? String {
                self.flowId = id
            }
            print("✅ OTP started for \(method), flowId: \(flowId)")
            self.isLoading = false
            self.currentStep = .otpEntry
            
        case "otp_verified":
            print("✅ OTP verified successfully")
            if let userId = data["userId"] as? String,
               let address = data["primaryEvmAddress"] as? String,
               let email = data["email"] as? String {
                
                self.appState.userInfo = WalletUserInfo(
                    userId: userId,
                    primaryEvmAddress: address,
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
            
        case "wallet_ready":
            print("🎉 Wallet ready with real user data!")
            
            self.isLoading = false
            self.errorMessage = ""
            
            if let userId = data["userId"] as? String,
               let address = data["primaryEvmAddress"] as? String {
                
                let email = data["email"] as? String
                
                self.appState.userInfo = WalletUserInfo(
                    userId: userId,
                    primaryEvmAddress: address,
                    email: email,
                    accessToken: data["accessToken"] as? String ?? "verified"
                )
                
                print("✅ Real wallet data loaded for user: \(userId)")
                print("📍 Address: \(address)")
                print("📧 Email: \(email ?? "none")")
                
                self.appState.currentView = .wallet
                self.appState.walletReady = true
            } else {
                print("⚠️ wallet_ready message missing user data")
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
            
        case "auth_check_result":
            if let isSignedIn = data["isSignedIn"] as? Bool, isSignedIn {
                print("🔍 Auth status check: isSignedIn = true")
                print("🔄 User already authenticated, going to wallet")
                
                // Stop any loading states
                self.isLoading = false
                self.errorMessage = ""
                
                if let user = data["user"] as? [String: Any],
                   let userId = user["id"] as? String,
                   let address = user["primaryEvmAddress"] as? String {
                    
                    self.appState.userInfo = WalletUserInfo(
                        userId: userId,
                        primaryEvmAddress: address,
                        email: user["email"] as? String,
                        accessToken: "existing"
                    )
                    
                    print("✅ Setting wallet ready for existing user: \(userId)")
                    self.appState.currentView = .wallet
                    self.appState.walletReady = true
                } else {
                    print("⚠️ User data incomplete, showing wallet anyway")
                    // Even if user data is incomplete, show the wallet
                    self.appState.walletReady = true
                }
            } else {
                print("🔍 Auth status check: isSignedIn = false")
            }
            
        default:
            print("Unknown CDP message type: \(type)")
        }
    }
}

class CDPMessageHandler: NSObject, WKScriptMessageHandler {
    var parentCallback: ((String, [String: Any]) -> Void)?
    
    init(parentCallback: @escaping (String, [String: Any]) -> Void) {
        self.parentCallback = parentCallback
        super.init()
    }
    
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "cdpNative",
              let messageString = message.body as? String,
              let messageData = messageString.data(using: .utf8) else {
            return
        }
        
        do {
            if let json = try JSONSerialization.jsonObject(with: messageData, options: []) as? [String: Any],
               let type = json["type"] as? String,
               let data = json["data"] as? [String: Any] {
                parentCallback?(type, data)
            }
        } catch {
            print("❌ Failed to parse CDP message: \(error)")
        }
    }
}

struct WalletDisplayView: View {
    let userInfo: WalletUserInfo
    let onSignOut: () -> Void
    
    var body: some View {
        VStack(spacing: 24) {
            // Wallet header
            VStack(spacing: 16) {
                Image(systemName: "wallet.pass.fill")
                    .font(.system(size: 50))
                    .foregroundColor(.blue)
                
                Text("Wallet Ready")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            }
            
            // Wallet info
            VStack(spacing: 16) {
                // Address
                VStack(spacing: 8) {
                    Text("Address")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                        .textCase(.uppercase)
                        .tracking(1)
                    
                    Button(action: copyAddress) {
                        HStack {
                            Text(formatAddress(userInfo.primaryEvmAddress))
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(.white)
                            
                            Image(systemName: "doc.on.doc")
                                .font(.caption)
                                .foregroundColor(.blue)
                        }
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.1))
                    )
                }
                
                // User ID
                if let email = userInfo.email {
                    VStack(spacing: 8) {
                        Text("Email")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.7))
                            .textCase(.uppercase)
                            .tracking(1)
                        
                        Text(email)
                            .font(.subheadline)
                            .foregroundColor(.white)
                    }
                }
            }
            
            // Sign out button
            Button("Sign Out") {
                onSignOut()
            }
            .foregroundColor(.red)
            .padding(.top)
        }
    }
    
    func formatAddress(_ address: String) -> String {
        if address.count > 10 {
            return "\(address.prefix(6))...\(address.suffix(4))"
        }
        return address
    }
    
    func copyAddress() {
        UIPasteboard.general.string = userInfo.primaryEvmAddress
        // Could add haptic feedback here
    }
}

struct CustomTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(18)
            .background(Color.white.opacity(0.8))
            .cornerRadius(16)
            .font(.system(size: 16, weight: .medium))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.5), lineWidth: 2)
            )
            .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
    }
}

class WebViewDelegate: NSObject, WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        print("✅ WebView finished loading")
        
        // Test if the page loaded correctly by checking for CDP
        webView.evaluateJavaScript("window.location.href") { result, error in
            if let url = result as? String {
                print("📍 WebView loaded URL: \(url)")
            }
        }
        
        // Check if the page content loaded
        webView.evaluateJavaScript("document.title") { result, error in
            if let title = result as? String {
                print("📄 Page title: \(title)")
            }
        }
        
        // Check if our main script loaded
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            webView.evaluateJavaScript("typeof window") { result, error in
                print("🌐 window object: \(result ?? "undefined")")
            }
            
            webView.evaluateJavaScript("Object.keys(window).filter(k => k.includes('sign')).join(', ')") { result, error in
                print("🔍 Available sign functions: \(result ?? "none")")
            }
            
            // Force the functions to be available
            let forceScript = """
            if (typeof window.signInWithEmail === 'undefined') {
                console.log('❌ CDP functions not loaded - forcing manual setup');
                // Try to trigger the script loading
                if (window.loadCDPCore) {
                    window.loadCDPCore();
                }
            }
            """
            webView.evaluateJavaScript(forceScript) { _, _ in }
        }
    }
    
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        print("❌ WebView failed to load: \(error.localizedDescription)")
    }
    
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        print("❌ WebView provisional navigation failed: \(error.localizedDescription)")
    }
}

// MARK: - Button Styles
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color(red: 0.4, green: 0.49, blue: 0.92), // #667eea
                                Color(red: 0.46, green: 0.29, blue: 0.64), // #764ba2
                                Color(red: 0.96, green: 0.34, blue: 0.42)   // #f5576c
                            ]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .opacity(configuration.isPressed ? 0.8 : 1.0)
                    .shadow(color: Color(red: 0.4, green: 0.49, blue: 0.92).opacity(0.4), radius: 12, x: 0, y: 6)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
} 