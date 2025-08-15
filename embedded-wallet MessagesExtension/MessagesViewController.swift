//
//  MessagesViewController.swift
//  embedded-wallet MessagesExtension
//
//  Created by Aus Heller on 8/9/25.
//

import UIKit
import Messages
import WebKit

class MessagesViewController: MSMessagesAppViewController {
    var walletView: WebWalletView!
    private let bridge = MessageBridge()
    private let toast = ToastView()

    override func viewDidLoad() {
        super.viewDidLoad()

        // Remove storyboard placeholder views
        view.subviews.forEach { $0.removeFromSuperview() }
        view.backgroundColor = .clear

        walletView = WebWalletView(appBoundDomains: AppConfig.appBoundDomains)
        walletView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(walletView)
        NSLayoutConstraint.activate([
            walletView.topAnchor.constraint(equalTo: view.topAnchor),
            walletView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            walletView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            walletView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Bridge setup
        walletView.addScriptMessageHandler(bridge, name: "bridge")
        walletView.addScriptMessageHandler(TelemetryBridge(), name: "telemetry")
        bridge.handlers.onReady = { [weak self] in
            guard let self else { return }
            self.postMode()
            self.postTheme()
        }
        bridge.handlers.onRequestExpand = { [weak self] in self?.requestPresentationStyle(.expanded) }
        bridge.handlers.onHaptic = { style in
            if let h = HapticStyle(rawValue: style) { Haptics.trigger(h) }
        }
        bridge.handlers.onToast = { [weak self] _, text in
            guard let self else { return }
            DispatchQueue.main.async { self.toast.show(text: text, in: self.view) }
        }
        bridge.handlers.onShareMessage = { [weak self] payload in
            self?.insertShareMessage(payload: payload)
        }
        bridge.handlers.onOpenQR = { [weak self] in
            self?.presentQRScanner()
        }

        // Load web (with fallback demo if example domain not replaced)
        if AppConfig.webBaseURL.host == "wallet.example.com" {
            walletView.webView.loadHTMLString(FallbackHTML.content, baseURL: nil)
        } else {
            walletView.load(url: AppConfig.imessageURL)
        }
    }

    override func willTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        super.willTransition(to: presentationStyle)
        postMode(style: presentationStyle)
    }

    private func postMode(style: MSMessagesAppPresentationStyle? = nil) {
        let style = style ?? presentationStyle
        let mode = (style == .expanded) ? "expanded" : "compact"
        walletView.webView.postNativeMessage(NativeMessageEnvelope<EmptyPayload>(type: .modeChanged, mode: mode))
    }

    private func postTheme() {
        let isDark = traitCollection.userInterfaceStyle == .dark
        let value = isDark ? "dark" : "light"
        walletView.webView.postNativeMessage(NativeMessageEnvelope<EmptyPayload>(type: .theme, value: value, accent: nil))
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.userInterfaceStyle != traitCollection.userInterfaceStyle {
            postTheme()
        }
    }

    private func insertShareMessage(payload: ShareMessagePayload) {
        guard let conversation = activeConversation else { return }

        let layout = MSMessageTemplateLayout()
        layout.caption = payload.title
        layout.subcaption = payload.amount
        layout.trailingSubcaption = payload.link

        let message = MSMessage()
        message.layout = layout
        if let url = URL(string: payload.link) { message.url = url }

        conversation.insert(message) { error in
            if let error {
                self.walletView.webView.postNativeMessage(NativeMessageEnvelope<EmptyPayload>(type: .error, code: "VALIDATION", message: error.localizedDescription))
            } else {
                Haptics.trigger(.success)
            }
        }
    }
}
