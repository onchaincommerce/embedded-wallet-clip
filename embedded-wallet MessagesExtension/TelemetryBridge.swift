import Foundation
import WebKit

final class TelemetryBridge: NSObject, WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "telemetry" else { return }
        if let dict = message.body as? [String: Any] {
            let name = dict["event"] as? String ?? "event"
            var props: [String: String] = [:]
            if let p = dict["props"] as? [String: Any] {
                p.forEach { key, value in props[key] = String(describing: value) }
            }
            Telemetry.log(name, props)
        } else if let str = message.body as? String {
            Telemetry.log("telemetry", ["raw": str])
        } else {
            Telemetry.log("telemetry", [:])
        }
    }
} 