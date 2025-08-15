import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "wallet.pass.fill")
                .font(.system(size: 64))
                .foregroundColor(.blue)
            
            Text("Embedded Wallet")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("Access your wallet instantly with App Clips")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            VStack(spacing: 16) {
                Text("Scan QR codes or tap NFC tags to launch the wallet instantly")
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                
                Button("Learn More") {
                    // Open App Store or info page
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
        .padding(32)
    }
}

#Preview {
    ContentView()
} 