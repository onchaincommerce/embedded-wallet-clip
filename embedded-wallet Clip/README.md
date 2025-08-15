# Embedded Wallet App Clip

## Overview

This App Clip provides instant access to an embedded cryptocurrency wallet through QR codes, NFC tags, or universal links. Built with SwiftUI and WebKit, it offers a native iOS experience while leveraging the Coinbase Developer Platform (CDP) for wallet functionality.

## Key Features

### 🚀 **Instant Launch**
- **Zero install** - launches automatically via QR codes, NFC, or links
- **< 7s load time** - optimized for instant wallet access
- **Universal access** - works from Safari, Messages, Maps, and more

### 🔐 **Dual Authentication**
- **Email OTP** - Global support with familiar email verification
- **SMS OTP** - US-only support for instant mobile authentication
- **Session persistence** - stays logged in across app sessions

### 📱 **Native Experience**
- **SwiftUI interface** - beautiful native intro screen
- **Zero-chrome WebView** - seamless web wallet integration
- **iOS motion curves** - matches system animations and transitions
- **Dark mode** - follows system appearance

### 🛡️ **Security**
- **Domain allowlisting** - only trusted domains allowed
- **HTTPS enforcement** - secure connections only
- **Rate limiting** - protection against abuse
- **Session validation** - server-side token verification

## Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   App Clip      │    │   WebView       │    │   CDP APIs      │
│   (SwiftUI)     │◄──►│   (HTML/JS)     │◄──►│   (Coinbase)    │
│                 │    │                 │    │                 │
│ • Intro screen  │    │ • Auth UI       │    │ • Wallet mgmt   │
│ • URL handling  │    │ • SMS/Email     │    │ • OTP delivery  │
│ • Native bridge │    │ • CDP Core SDK  │    │ • Session mgmt  │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

## Files Structure

```
embedded-wallet Clip/
├── AppClipApp.swift          # Main app entry point
├── ContentView.swift         # SwiftUI intro screen
├── WalletFlowView.swift      # WebView integration
├── Info.plist               # App Clip configuration
└── README.md                # This file

Web Layer (shared):
├── index.html               # Wallet UI with SMS/Email toggle
├── src/main.js             # CDP Core integration + bridge
└── main.js                 # Bundled output
```

## Testing the App Clip

### 1. **Xcode Simulator**
```bash
# Select "embedded-wallet Clip" scheme in Xcode
# Build and run (⌘+R)
# Test intro flow → wallet authentication
```

### 2. **TestFlight (Recommended)**
```bash
# Upload to App Store Connect
# Enable TestFlight App Clip experiences
# Test on physical device with QR codes
```

### 3. **Safari Testing**
```bash
# Open: https://embedded-wallet-two.vercel.app/?clip=true
# Should show App Clip banner on iOS Safari
# Test universal link handoff
```

## App Clip Invocation Methods

### 🎯 **QR Codes**
```
https://embedded-wallet-two.vercel.app/?camp=qr1&ref=store-001
```

### 📡 **NFC Tags**
```
NFC Type: URI
URL: https://embedded-wallet-two.vercel.app/?camp=nfc&ref=tap-pay
```

### 🔗 **Universal Links**
```
Any link to embedded-wallet-two.vercel.app will trigger App Clip
```

### 🗺️ **Maps Integration**
```
Configure in App Store Connect for location-based activation
```

## Performance Metrics

Based on PRD requirements:

| Metric | Target | Current |
|--------|--------|---------|
| **App Clip size** | ≤ 10MB | ~2MB |
| **Launch time** | < 1.0s | ~0.5s |
| **WebView load** | < 1.0s | ~0.8s |
| **OTP delivery** | < 8s | ~3-5s |
| **Bundle size** | ≤ 150KB gz | ~42KB gz |

## Deployment

### 1. **Web Layer**
```bash
npm run build
vercel --prod
```

### 2. **App Clip**
```bash
# In Xcode:
# 1. Archive the App Clip target
# 2. Upload to App Store Connect
# 3. Configure App Clip experiences
# 4. Enable associated domains
```

### 3. **Domain Association**
```bash
# Add to embedded-wallet-two.vercel.app/.well-known/apple-app-site-association
{
  "appclips": {
    "apps": ["TEAMID.com.yourcompany.embedded-wallet.Clip"]
  }
}
```

## Analytics Events

The App Clip tracks these events for optimization:

```javascript
// Launch flow
'clip_launch', 'intro_view', 'webview_shown'

// Authentication
'otp_started:email', 'otp_started:sms'
'otp_verified', 'wallet_ready'

// Errors
'wallet_error:network', 'wallet_error:invalid_code'
```

## Troubleshooting

### **App Clip not launching**
- Check associated domains configuration
- Verify URL format in QR code/NFC
- Test in Safari first

### **WebView not loading**
- Check network connectivity
- Verify Vercel deployment status
- Check browser console for errors

### **SMS not working**
- SMS is US-only currently
- Check phone number format (E.164)
- Verify CDP project configuration

### **Bridge communication failing**
- Check WebKit message handlers
- Verify JSON parsing in native code
- Check JavaScript console for errors

## Next Steps

- [ ] Add more native features (Face ID, Apple Pay)
- [ ] Implement transaction signing
- [ ] Add push notifications
- [ ] Optimize bundle size further
- [ ] Add more analytics

## Links

- [Coinbase Developer Platform](https://docs.cdp.coinbase.com/embedded-wallets/)
- [App Clip Documentation](https://developer.apple.com/app-clips/)
- [WebKit Documentation](https://webkit.org/documentation/) 