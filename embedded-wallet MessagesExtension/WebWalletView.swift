import UIKit
import WebKit

final class WebWalletView: UIView {
    let webView: WKWebView

    init(appBoundDomains: [String]) {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.defaultWebpagePreferences.preferredContentMode = .recommended
        // Do not limit to app-bound domains; CDP SDK calls external endpoints.
        config.limitsNavigationsToAppBoundDomains = false
        config.websiteDataStore = .default()
        config.userContentController = WKUserContentController()

        self.webView = WKWebView(frame: .zero, configuration: config)
        super.init(frame: .zero)
        setupWebView()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupWebView() {
        backgroundColor = .clear
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isMultipleTouchEnabled = true
        webView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(webView)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: topAnchor),
            webView.leadingAnchor.constraint(equalTo: leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    func addScriptMessageHandler(_ handler: WKScriptMessageHandler, name: String) {
        webView.configuration.userContentController.add(handler, name: name)
    }

    func removeScriptMessageHandler(name: String) {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: name)
    }

    func load(url: URL) {
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        webView.load(request)
    }

    func postMessageToWeb(jsonString: String) {
        // Use window.postMessage for broad compatibility
        let escaped = jsonString
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
        let js = "window.postMessage(JSON.parse(\"\(escaped)\"), '*');"
        webView.evaluateJavaScript(js, completionHandler: nil)
    }
} 