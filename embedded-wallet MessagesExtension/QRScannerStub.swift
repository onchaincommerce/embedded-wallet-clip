import UIKit
import AVFoundation

extension MessagesViewController {
    func presentQRScanner() {
        // For v0.1 stub, immediately send a fake result. Replace with real AVCapture session later.
        let fake = "0x000000000000000000000000000000000000dead"
        walletView.webView.postNativeMessage(NativeMessageEnvelope<EmptyPayload>(type: .qrResult, data: fake))
        Haptics.trigger(.light)
    }
} 