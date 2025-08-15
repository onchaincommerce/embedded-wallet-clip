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
                Text("To use your wallet:")
                    .font(.headline)
                
                VStack(alignment: .leading, spacing: 8) {
                    Label("Scan a QR code", systemImage: "qrcode")
                    Label("Tap an NFC tag", systemImage: "dot.radiowaves.left.and.right")
                    Label("Open a Universal Link", systemImage: "link")
                }
                .font(.body)
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(12)
        }
        .padding(32)
    }
}

#Preview {
    ContentView()
} 