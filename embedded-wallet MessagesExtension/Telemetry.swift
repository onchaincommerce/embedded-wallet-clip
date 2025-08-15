import Foundation

enum Telemetry {
    static func log(_ name: String, _ props: [String: String] = [:]) {
        #if DEBUG
        print("[Telemetry] \(name) :: \(props)")
        #endif
        // TODO: hook into real analytics if needed
    }
} 