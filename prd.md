PRD — App‑Clip‑First Native‑Feeling CDP Embedded Wallet (Self‑Custody)

Status: Draft v1.1 · Last updated: Aug 14, 2025 · Owner: <you/pm> · Design:  · iOS:  · Web:  · Backend: 

⸻

1) Summary

We will ship an App Clip–first experience that provisions and uses CDP Embedded Self‑Custody Wallets with Email/SMS OTP while looking and feeling 100% native. Users will scan a QR code or tap NFC, the App Clip launches instantly, shows a beautiful login, completes OTP, and the wallet is created. No full‑app download required (full app remains a thin shell for later productization).

Key truths
	•	CDP Embedded Wallets today are Web/JS SDK with OTP (Email global, SMS US‑only). No native/RN SDK yet.
	•	We will embed a zero‑chrome WKWebView that hosts a minimal wallet page on our allow‑listed HTTPS domain. All visual polish matches iOS.
	•	Our own auth (e.g., SIWA/Face ID) can guard our UI, but wallet provisioning is via CDP OTP.

⸻

2) Objectives & Non‑Goals

Objectives
	•	App Clip first: zero install, invoke via QR/NFC/App Clip Code.
	•	Time‑to‑ready (wallet screen displayed) ≤ 7s P95 on Wi‑Fi, ≤ 12s P95 on LTE (cold start).
	•	OTP completion rate ≥ 92%; resend rate ≤ 15%; cancel rate ≤ 10%.
	•	Experience indistinguishable from native (design sign‑off required).

Non‑Goals
	•	No visible Safari sheet (ASWebAuthenticationSession) by default.
	•	No LocalAuthentication Face ID prompts inside the App Clip (system sheets may use biometrics implicitly, but we don’t call LAContext).
	•	No server‑custodied wallets, no legacy MPC v1, no deep link to Coinbase Wallet app.

⸻

3) Invocation & Routing

Entry points
	•	App Clip Codes / QR / NFC on physical signage or web.
	•	Universal Link: https://clip.yourdomain.com/wallet?camp=qr1&ref=... (maps to App Clip via associated domains).

Routing rules
	•	If App Clip available → launch App Clip target.
	•	If unsupported device → fall back to web landing.
	•	Pass through UTM/state (camp, ref, intent) for analytics and server verification.

⸻

4) Architecture Overview

Native (App Clip target)
	•	SwiftUI shell with WalletFlowView.
	•	Presents WKWebView (zero‑chrome) for wallet steps.
	•	JS↔︎Native bridge for events, errors, and completion.

Hosted Wallet Page (Web)
	•	Tiny single‑page app at https://wallet.yourdomain.com/clip.
	•	Uses @coinbase/cdp-core or @coinbase/cdp-react to run Email/SMS OTP and establish an End‑User session.
	•	Emits {cdpUserId, primaryEvmAddress, accessToken} to native via webkit.messageHandlers.native.postMessage(...).

Backend
	•	Validates access tokens server‑side.
	•	Stores mapping: ourUserId ⇄ cdpUserId (+ primaryEvmAddress).
	•	Issues our own short‑lived app session (JWT) for downstream APIs.

CDP
	•	Project configured with allow‑listed HTTPS domain(s) only.

⸻

5) UX / Visual Requirements
	•	Indistinguishable from native: use system font (-apple-system, SF Pro), 8/12/16/24 spacing grid, iOS motion curves.
	•	Zero chrome: no browser bars; our own nav/header only.
	•	Dark mode: support prefers-color-scheme.
	•	OTP: single field with autocomplete="one-time-code", numeric keypad, resend within 30s, clear error copy.
	•	Skeletons: native‑style shimmer while SDK warms.
	•	Success: show address (shortened), network (Base/Ethereum), and primary action (“Done”, “View onchain action”, etc.).

⸻

6) Flows

6.1 First‑time (cold)
	1.	User scans/taps → App Clip launches into Wallet Intro screen with primary CTA Continue.
	2.	On tap, we present the WebView, preload SDK, and show Email/SMS selection.
	3.	User enters email/phone → receives OTP → submits.
	4.	Web page establishes CDP end‑user session, creates/links wallet, then posts result to native.
	5.	Native validates via backend, stores lightweight session flag, and shows Wallet Ready (address, actions).

6.2 Returning (warm)
	•	If web session still valid, SDK emits isSignedIn=true → skip OTP and go straight to Wallet Ready.
	•	If expired or device change → return to OTP quickly (pre‑filled contact if allowed).

6.3 Errors
	•	Invalid code, rate limit, network loss, SMS not delivered. Clear messages; retry with backoff; optional switch to email.

⸻

7) Technical Requirements

7.1 WebView container (Swift)
	•	Zero‑chrome WKWebView with:
	•	isOpaque = false, backgrounds .clear, scrollView.bounces = false.
	•	WKNavigationDelegate locks navigation to our domain.
	•	Shared WKProcessPool for session continuity during the Clip lifetime.
	•	Bridge
	•	JS → Native: window.webkit.messageHandlers.native.postMessage(JSON.stringify({ type, payload })).
	•	Native → JS: webView.evaluateJavaScript("window.wallet?.dispatch('action', {...})").

7.2 Hosted page
	•	Single bundle ≤ 150 KB gz target, HTTP/2, immutable cache headers.
	•	Inline critical CSS, lazy‑load CDP SDK after skeleton.
	•	OTP field: <input autocomplete="one-time-code" inputmode="numeric" />.

7.3 Backend
	•	/auth/cdp/validate — POST { accessToken } → { endUser, evmAccounts[] } (validated via CDP API).
	•	/user/link — associates our user/session with cdpUserId.
	•	Log wallet events with request IDs for tracing.

7.4 Security
	•	Allow‑list only https://wallet.yourdomain.com (prod) and https://staging-wallet.yourdomain.com (staging) in CDP.
	•	HSTS, CSP (default-src 'self'; connect-src https://api.cdp.coinbase.com ...).
	•	CSRF state/nonce in the launch URL, verified on postMessage payloads.
	•	Short TTLs; never persist CDP tokens long‑term client‑side.

⸻

8) Performance Budget & Telemetry
	•	App Clip size: target ≤ 10 MB total compressed; wallet web bundle ≤ 150 KB gz.
	•	Timings (P95):
	•	App Clip launch → Intro screen: < 1.0s
	•	Intro → WebView first paint: < 1.0s
	•	OTP start → code delivered (SMS): < 8s US median
	•	OTP verify → Wallet Ready: < 1.5s
	•	Instrumentation (front + web):
	•	clip_launch, intro_view, webview_shown, otp_started:{email|sms}, otp_received, otp_verified, wallet_ready, wallet_error:{code}.

⸻

9) Analytics / Event Schema (examples)

{
  "event": "otp_started",
  "method": "sms",
  "campaign": "qr1",
  "ref": "store-001",
  "device": "iPhone15,3",
  "iOS": "17.6",
  "clip": true
}


⸻

10) Error Handling & UX Copy
	•	SMS not received: “Text messages can take up to a minute. You can try email instead.” [Resend in 30s]
	•	Invalid code: “That code doesn’t look right. Try again or resend.”
	•	Rate limited: “Too many attempts. Please wait a couple minutes and try again.”
	•	Network offline: “You’re offline. We’ll retry automatically.” [Retry spinner]

⸻

11) Compliance & Review Notes
	•	We do not present third‑party social logins in the Clip; primary auth is OTP.
	•	If a future version adds third‑party login, we must include Sign in with Apple in the same surfaces.
	•	No collection of sensitive PII beyond email/phone for OTP; privacy policy link in overflow.

⸻

12) Dev Notes / Snippets

WKWebView host (simplified)

struct WalletWebView: UIViewRepresentable {
  let url: URL
  class Coordinator: NSObject, WKScriptMessageHandler {
    var onMessage: (String) -> Void
    init(onMessage: @escaping (String) -> Void) { self.onMessage = onMessage }
    func userContentController(_ uc: WKUserContentController, didReceive message: WKScriptMessage) {
      guard message.name == "native", let s = message.body as? String else { return }
      onMessage(s)
    }
  }
  func makeUIView(context: Context) -> WKWebView {
    let cfg = WKWebViewConfiguration()
    cfg.userContentController.add(context.coordinator, name: "native")
    let wv = WKWebView(frame: .zero, configuration: cfg)
    wv.isOpaque = false; wv.backgroundColor = .clear; wv.scrollView.backgroundColor = .clear
    wv.load(URLRequest(url: url))
    return wv
  }
  func updateUIView(_ uiView: WKWebView, context: Context) {}
  func makeCoordinator() -> Coordinator { Coordinator { payload in /* parse + call backend */ } }
}

Web emit (inside hosted page)

function emit(type, payload){
  window.webkit?.messageHandlers?.native?.postMessage(JSON.stringify({type, payload}))
}
// after verify OTP
emit('wallet_ready', { userId, primaryEvmAddress, accessToken })


⸻

13) Testing Plan
	•	Unit: bridge message parsing, token validation, error states.
	•	Integration: real OTP to staging numbers/emails; rate limit and resend.
	•	Field tests: LTE/3G, low‑storage device, high latency; QR/NFC from physical signage.
	•	App Review: validate copy, privacy links, associated domains.

⸻

14) Rollout & Milestones
	•	M1 (1–2 wks): Hosted page skeleton + WKWebView shell; postMessage round‑trip.
	•	M2 (1–2 wks): OTP flows + backend validation; analytics; error handling.
	•	M3 (1 wk): Visual polish; dark mode; performance passes; size audit.
	•	M4 (1 wk): Beta field test via TestFlight App Clip experiences; signage.
	•	Launch: Enable production domains in CDP; push App Clip experiences live.

⸻

15) Open Questions
	•	Do we want email‑only internationally and SMS inside US, or always show both?
	•	Should we display the full EVM address or a short hash plus ENS‑style alias if available?
	•	Any future need for developer‑delegated auth to remove OTP UI later?
	•	Do we present a “Get the full app” prompt after success, or keep Clip‑only?