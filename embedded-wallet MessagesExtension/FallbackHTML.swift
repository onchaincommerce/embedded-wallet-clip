import Foundation

enum FallbackHTML {
    static let content = """
<!DOCTYPE html>
<html lang=\"en\">
<head>
<meta name=\"viewport\" content=\"width=device-width, initial-scale=1, viewport-fit=cover\"/>
<title>Embedded Wallet (Fallback)</title>
<style>
  html, body { margin:0; padding:0; height:100%; background: transparent; color: white; font-family: -apple-system, BlinkMacSystemFont, 'SF Pro Text', sans-serif; }
  .root { display:flex; flex-direction:column; min-height:100%; box-sizing:border-box; padding: 16px; padding-bottom: calc(env(safe-area-inset-bottom) + 16px); background: #0b0b0c; }
  .card { background: #141416; border-radius: 16px; padding: 16px; border: 1px solid rgba(255,255,255,0.06); }
  .row { display:flex; gap:12px; align-items:center; }
  button { -webkit-appearance:none; appearance:none; background:#1769FF; color:white; border:none; padding:12px 16px; border-radius:12px; font-size:16px; }
  input { background:#0e0e10; color:white; border:1px solid rgba(255,255,255,0.12); border-radius:10px; padding:10px 12px; width:100%; font-size:16px; }
  .muted { color:#b5b5b8; font-size: 13px; }
</style>
</head>
<body>
<div class=\"root\">
  <div class=\"card\">
    <h2 style=\"margin:0 0 12px 0;\">Connect Wallet</h2>
    <p class=\"muted\" style=\"margin:0 0 12px 0;\">Email OTP via Coinbase CDP Embedded Wallet</p>
    <div class=\"row\">
      <input id=\"email\" type=\"email\" placeholder=\"you@example.com\" autocomplete=\"email\"/>
      <button id=\"btn\">Send OTP</button>
    </div>
  </div>
  <div id=\"status\" class=\"muted\" style=\"margin-top:12px;\"></div>
</div>
<script>
const projectId = "457976ad-1669-44b0-b45c-bd49357c336d";
function postNative(msg) {
  try { window.webkit?.messageHandlers?.bridge?.postMessage(msg); } catch {}
}
function toast(text, level='info') { postNative({ type:'toast', level, text }); }
function haptic(style='light') { postNative({ type:'ui:haptic', style }); }
function requestExpand() { postNative({ type:'requestExpand' }); }

// Simulated OTP flow for fallback demo only
async function fakeSendOtp(email) {
  document.getElementById('status').textContent = `OTP sent to ${email}. Use 123456.`;
  haptic('light');
}

async function fakeVerifyOtp(code) {
  if (code === '123456') return { ok: true };
  return { ok: false, error: 'Invalid code' };
}

document.getElementById('btn').addEventListener('click', async () => {
  const email = document.getElementById('email').value.trim();
  if (!email) return toast('Enter your email');
  requestExpand();
  await fakeSendOtp(email);
  const code = prompt('Enter OTP code (use 123456 for demo)');
  const res = await fakeVerifyOtp(code||'');
  if (res.ok) {
    toast('Connected'); haptic('success');
    // In real app, load balances / recent tx here
  } else {
    toast(res.error || 'Failed', 'error'); haptic('error');
  }
});

window.addEventListener('message', (e) => {
  // Listen for mode/theme if needed in fallback
});

// Notify ready
postNative({ type: 'ready' });
</script>
</body>
</html>
"""
} 