import Foundation

enum AppConfig {
    static let cdpProjectId = "457976ad-1669-44b0-b45c-bd49357c336d"

    static let webBaseURL = URL(string: "https://embedded-wallet-two.vercel.app")!
    static let webIMMessagePath = "/"

    static var imessageURL: URL {
        var components = URLComponents(url: webBaseURL.appendingPathComponent(webIMMessagePath), resolvingAgainstBaseURL: false)!
        var queryItems: [URLQueryItem] = []
        queryItems.append(URLQueryItem(name: "projectId", value: cdpProjectId))
        components.queryItems = queryItems
        return components.url!
    }

    static let appBoundDomains: [String] = [
        "embedded-wallet-two.vercel.app"
    ]
} 