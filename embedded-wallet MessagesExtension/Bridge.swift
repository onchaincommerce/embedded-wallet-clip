import Foundation
import WebKit
import Messages
import UIKit

enum WebToNativeMessage: String {
    case ready
    case requestExpand
    case uiHaptic = "ui:haptic"
    case toast
    case shareMessage = "share:message"
    case txSubmitted = "tx:submitted"
    case txConfirmed = "tx:confirmed"
    case openQR = "open:qrcamera"
}

struct ShareMessagePayload: Codable {
    let title: String
    let amount: String
    let link: String
}

final class MessageBridge: NSObject, WKScriptMessageHandler {
    struct Handlers {
        var onReady: (() -> Void)?
        var onRequestExpand: (() -> Void)?
        var onHaptic: ((String) -> Void)?
        var onToast: ((String, String) -> Void)? // level, text
        var onShareMessage: ((ShareMessagePayload) -> Void)?
        var onTxSubmitted: ((String) -> Void)?
        var onTxConfirmed: ((String) -> Void)?
        var onOpenQR: (() -> Void)?
    }

    private let channelName: String
    var handlers = Handlers()

    init(channelName: String = "bridge") {
        self.channelName = channelName
        super.init()
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == channelName else { return }
        guard let body = message.body as? [String: Any] else { return }
        guard let type = body["type"] as? String else { return }

        switch type {
        case WebToNativeMessage.ready.rawValue:
            handlers.onReady?()
        case WebToNativeMessage.requestExpand.rawValue:
            handlers.onRequestExpand?()
        case WebToNativeMessage.uiHaptic.rawValue:
            if let style = body["style"] as? String { handlers.onHaptic?(style) }
        case WebToNativeMessage.toast.rawValue:
            if let level = body["level"] as? String, let text = body["text"] as? String {
                handlers.onToast?(level, text)
            }
        case WebToNativeMessage.shareMessage.rawValue:
            if let payload = body["payload"] as? [String: Any] {
                do {
                    let data = try JSONSerialization.data(withJSONObject: payload, options: [])
                    let decoded = try JSONDecoder().decode(ShareMessagePayload.self, from: data)
                    handlers.onShareMessage?(decoded)
                } catch { }
            }
        case WebToNativeMessage.txSubmitted.rawValue:
            if let hash = body["hash"] as? String { handlers.onTxSubmitted?(hash) }
        case WebToNativeMessage.txConfirmed.rawValue:
            if let hash = body["hash"] as? String { handlers.onTxConfirmed?(hash) }
        case WebToNativeMessage.openQR.rawValue:
            handlers.onOpenQR?()
        default:
            break
        }
    }
}

enum NativeToWebMessage: String {
    case modeChanged
    case theme
    case deepLink
    case qrResult
    case error
}

struct EmptyPayload: Codable {}

struct NativeMessageEnvelope<T: Codable>: Codable {
    let type: String
    let payload: T?
    let mode: String?
    let value: String?
    let accent: String?
    let url: String?
    let data: String?
    let code: String?
    let message: String?

    init(type: NativeToWebMessage, payload: T? = nil, mode: String? = nil, value: String? = nil, accent: String? = nil, url: String? = nil, data: String? = nil, code: String? = nil, message: String? = nil) {
        self.type = type.rawValue
        self.payload = payload
        self.mode = mode
        self.value = value
        self.accent = accent
        self.url = url
        self.data = data
        self.code = code
        self.message = message
    }
}

extension WKWebView {
    func postNativeMessage<T: Codable>(_ envelope: NativeMessageEnvelope<T>) {
        guard let data = try? JSONEncoder().encode(envelope),
              let jsonString = String(data: data, encoding: .utf8) else { return }
        let escaped = jsonString
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
        let js = "window.postMessage(JSON.parse(\"\(escaped)\"), '*');"
        evaluateJavaScript(js, completionHandler: nil)
    }
} 