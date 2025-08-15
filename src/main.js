import { initialize, signInWithEmail, signInWithSms, verifyEmailOTP, verifySmsOTP, getCurrentUser, isSignedIn, signOut } from '@coinbase/cdp-core';

console.log('🚀 Page loaded successfully!');
console.log('🌐 URL:', window.location.href);

const params = new URLSearchParams(window.location.search);
const projectId = params.get('projectId') || '457976ad-1669-44b0-b45c-bd49357c336d';
const isAppClip = params.get('clip') === 'true' || window.APP_CLIP === true;
const isNativeMode = params.get('native') === 'true' || params.get('isNativeMode') === 'true' || 
                   (typeof window.webkit?.messageHandlers?.cdpNative !== 'undefined');
console.log('📋 Project ID:', projectId);
console.log('🎯 App Clip mode:', isAppClip);
console.log('📱 Native mode:', isNativeMode);

const inWebView = typeof window.webkit?.messageHandlers?.bridge !== 'undefined';
const inAppClip = typeof window.webkit?.messageHandlers?.native !== 'undefined';
console.log('📱 In WebView:', inWebView);
console.log('🎯 In App Clip:', inAppClip);

// UI Elements
const loginSection = document.getElementById('loginSection');
const otpSection = document.getElementById('otpSection');
const walletSection = document.getElementById('walletSection');
const emailInput = document.getElementById('email');
const phoneInput = document.getElementById('phone');
const sendBtn = document.getElementById('sendBtn');
const otpInput = document.getElementById('otp');
const verifyBtn = document.getElementById('verifyBtn');
const backBtn = document.getElementById('backBtn');
const balanceValue = document.getElementById('balanceValue');
const walletAddress = document.getElementById('walletAddress');
const userEmail = document.getElementById('userEmail');
const logoutBtn = document.getElementById('logoutBtn');
const status = document.getElementById('status');

// New: Auth method selection
const emailMethodBtn = document.getElementById('emailMethod');
const smsMethodBtn = document.getElementById('smsMethod');

let flowId = null;
let isInitialized = false;
let currentAuthMethod = 'email'; // 'email' or 'sms'

function setStatus(text, type = 'info') {
  console.log('📊', text);
  status.textContent = text;
  status.className = `status status-${type}`;
}

function hideStatus() {
  status.classList.add('hidden');
}

function showStatus() {
  status.classList.remove('hidden');
}

function showSection(targetSection) {
  // Hide all sections
  [loginSection, otpSection, walletSection].forEach(section => {
    section.classList.remove('active');
    setTimeout(() => section.classList.add('hidden'), 150);
  });
  
  // Show target section with animation
  setTimeout(() => {
    targetSection.classList.remove('hidden');
    setTimeout(() => targetSection.classList.add('active'), 10);
  }, 150);
}

// New: App Clip bridge communication
function postToAppClip(type, payload = {}) {
  if (inAppClip || isNativeMode) {
    try {
      const message = {
        type: type,
        data: payload
      };
      
      // Try both message handlers for compatibility
      if (window.webkit?.messageHandlers?.cdpNative) {
        window.webkit.messageHandlers.cdpNative.postMessage(JSON.stringify(message));
        console.log('📲 Posted to App Clip (cdpNative):', type, payload);
      } else if (window.webkit?.messageHandlers?.native) {
        window.webkit.messageHandlers.native.postMessage(JSON.stringify(message));
        console.log('📲 Posted to App Clip (native):', type, payload);
      }
    } catch (e) {
      console.log('Failed to post to App Clip:', e);
    }
  }
}

// Enhanced: Support both iMessage and App Clip
function postToNative(msg) {
  if (inWebView) {
    try {
      window.webkit.messageHandlers.bridge.postMessage(msg);
    } catch (e) {
      console.log('Failed to post to native:', e);
    }
  }
}

// New: Auth method selection
function selectAuthMethod(method) {
  currentAuthMethod = method;
  
  // Update UI
  emailMethodBtn.classList.toggle('active', method === 'email');
  smsMethodBtn.classList.toggle('active', method === 'sms');
  
  // Show/hide appropriate input
  emailInput.style.display = method === 'email' ? 'block' : 'none';
  phoneInput.style.display = method === 'sms' ? 'block' : 'none';
  
  // Update placeholder and button text
  if (method === 'email') {
    sendBtn.textContent = 'Send Code';
    emailInput.focus();
  } else {
    sendBtn.textContent = 'Send SMS';
    phoneInput.focus();
  }
  
  console.log('🔄 Auth method selected:', method);
}

async function fetchBalance(userEvmAccounts) {
  try {
    // For now, show placeholder balance
    // In a real app, you'd fetch the actual balance from blockchain
    return "0.00 ETH";
  } catch (error) {
    console.log('Could not fetch balance:', error);
    return "— ETH";
  }
}

async function initializeCDP() {
  try {
    console.log('📦 Initializing CDP Core...');
    setStatus('Initializing...', 'info');
    
    await initialize({
      projectId: projectId
    });
    
    console.log('✅ CDP Core initialized with project ID:', projectId);
    isInitialized = true;
    
    // Check if user is already signed in (session persistence)
    console.log('🔍 Checking for existing session...');
    const signedIn = await isSignedIn();
    console.log('📋 Is signed in:', signedIn);
    
    if (signedIn) {
      console.log('👤 User already signed in, restoring session...');
      await showUserInfo();
    } else {
      console.log('👤 No existing session found');
      setStatus('Ready to login', 'info');
    }
    
    // Analytics for App Clip
    if (isAppClip) {
      postToAppClip('analytics', {
        event: 'cdp_initialized',
        data: { projectId, signedIn }
      });
    }
    
  } catch (error) {
    console.error('❌ Failed to initialize CDP Core:', error);
    setStatus('Failed to initialize', 'error');
    
    if (isAppClip) {
      postToAppClip('wallet_error', {
        message: 'Failed to initialize wallet: ' + error.message
      });
    }
  }
}

async function showUserInfo() {
  try {
    const user = await getCurrentUser();
    console.log('👤 Current user:', user);
    
    // Update compact wallet display
    if (user.evmAccounts && user.evmAccounts.length > 0) {
      const address = user.evmAccounts[0];
      walletAddress.textContent = `${address.slice(0, 6)}...${address.slice(-4)}`;
      
      // Fetch and display balance
      const balance = await fetchBalance(user.evmAccounts);
      balanceValue.textContent = balance;
    } else {
      walletAddress.textContent = '—';
      balanceValue.textContent = '— ETH';
    }
    
    if (user.authenticationMethods && user.authenticationMethods.email) {
      userEmail.textContent = user.authenticationMethods.email.email;
    } else {
      userEmail.textContent = '—';
    }
    
    showSection(walletSection);
    hideStatus(); // Hide status when wallet is shown
    
    // Notify App Clip that wallet is ready
    if (isAppClip) {
      postToAppClip('wallet_ready', {
        userId: user.userId,
        primaryEvmAddress: user.evmAccounts[0] || '',
        email: user.authenticationMethods?.email?.email,
        accessToken: 'placeholder_token' // In real app, get actual token
      });
    }
    
  } catch (error) {
    console.error('❌ Failed to get user info:', error);
    setStatus('Failed to get user info', 'error');
    
    if (isAppClip) {
      postToAppClip('wallet_error', {
        message: 'Failed to get user info: ' + error.message
      });
    }
  }
}

// Initialize CDP when the page loads
initializeCDP();

// Expose CDP functions globally for native app integration
if (isNativeMode) {
  console.log('🔧 Setting up native mode - exposing CDP functions globally');
  
  // Create wrapper functions that wait for initialization
  window.signInWithEmail = async function(email) {
    while (!isInitialized) {
      console.log('⏳ Waiting for CDP initialization...');
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    console.log('📧 Calling signInWithEmail for:', email);
    return await signInWithEmail({ email });
  };
  
  window.signInWithSms = async function(phoneNumber) {
    while (!isInitialized) {
      console.log('⏳ Waiting for CDP initialization...');
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    console.log('📱 Calling signInWithSms for:', phoneNumber);
    return await signInWithSms({ phoneNumber });
  };
  
  window.verifyEmailOTP = async function(flowId, otp) {
    while (!isInitialized) {
      console.log('⏳ Waiting for CDP initialization...');
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    console.log('🔐 Calling verifyEmailOTP with code:', otp);
    return await verifyEmailOTP({ flowId, otp });
  };
  
  window.verifySmsOTP = async function(flowId, otp) {
    while (!isInitialized) {
      console.log('⏳ Waiting for CDP initialization...');
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    console.log('🔐 Calling verifySmsOTP with code:', otp);
    return await verifySmsOTP({ flowId, otp });
  };
  
  window.getCurrentUser = async function() {
    while (!isInitialized) {
      console.log('⏳ Waiting for CDP initialization...');
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    return await getCurrentUser();
  };
  
  window.isSignedIn = async function() {
    while (!isInitialized) {
      console.log('⏳ Waiting for CDP initialization...');
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    return await isSignedIn();
  };
  
  window.signOut = async function() {
    while (!isInitialized) {
      console.log('⏳ Waiting for CDP initialization...');
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    return await signOut();
  };
  
  console.log('✅ CDP wrapper functions exposed globally for native integration');
}

// Event Listeners

// New: Auth method selection
emailMethodBtn?.addEventListener('click', () => selectAuthMethod('email'));
smsMethodBtn?.addEventListener('click', () => selectAuthMethod('sms'));

sendBtn.addEventListener('click', async () => {
  console.log('🖱️ Send code clicked');
  const email = emailInput.value.trim();
  const phone = phoneInput.value.trim();
  
  if (currentAuthMethod === 'email' && !email) {
    setStatus('Please enter your email', 'error');
    emailInput.focus();
    return;
  }
  
  if (currentAuthMethod === 'sms' && !phone) {
    setStatus('Please enter your phone number', 'error');
    phoneInput.focus();
    return;
  }
  
  if (!isInitialized) {
    setStatus('Still initializing, please wait...', 'info');
    return;
  }
  
  sendBtn.innerHTML = '<span class="loading"></span>Sending...';
  sendBtn.disabled = true;
  setStatus('Sending verification code...', 'info');
  
  try {
    if (currentAuthMethod === 'email') {
      console.log('📧 Starting email authentication for:', email);
      
      const authResult = await signInWithEmail({
        email: email
      });
      
      flowId = authResult.flowId;
      console.log('✅ Email OTP sent, flowId:', flowId);
      
      // Analytics
      if (isAppClip) {
        postToAppClip('analytics', {
          event: 'otp_started',
          data: { method: 'email' }
        });
      }
      
    } else {
      console.log('📱 Starting SMS authentication for:', phone);
      
      const authResult = await signInWithSms({
        phoneNumber: phone
      });
      
      flowId = authResult.flowId;
      console.log('✅ SMS OTP sent, flowId:', flowId);
      
      // Analytics
      if (isAppClip) {
        postToAppClip('analytics', {
          event: 'otp_started',
          data: { method: 'sms' }
        });
      }
    }
    
    showSection(otpSection);
    setStatus('Code sent! Check your ' + (currentAuthMethod === 'email' ? 'email' : 'phone'), 'success');
    otpInput.focus();
    
    postToNative({ type: 'ui:haptic', style: 'light' });
    
  } catch (error) {
    console.error('❌ Failed to send OTP:', error);
    setStatus('Failed to send code: ' + error.message, 'error');
    postToNative({ type: 'ui:haptic', style: 'error' });
    
    if (isAppClip) {
      postToAppClip('wallet_error', {
        message: 'Failed to send verification code: ' + error.message
      });
    }
  } finally {
    sendBtn.innerHTML = currentAuthMethod === 'email' ? 'Send Code' : 'Send SMS';
    sendBtn.disabled = false;
  }
});

verifyBtn.addEventListener('click', async () => {
  const code = otpInput.value.trim();
  if (!code || code.length !== 6) {
    setStatus('Enter the 6-digit code', 'error');
    otpInput.focus();
    return;
  }
  
  if (!flowId || !isInitialized) {
    setStatus('Invalid state - please try again', 'error');
    return;
  }
  
  verifyBtn.innerHTML = '<span class="loading"></span>Verifying...';
  verifyBtn.disabled = true;
  setStatus('Verifying code...', 'info');
  
  try {
    console.log('🔐 Verifying OTP code...');
    
    let verifyResult;
    if (currentAuthMethod === 'email') {
      verifyResult = await verifyEmailOTP({
        flowId: flowId,
        otp: code
      });
    } else {
      verifyResult = await verifySmsOTP({
        flowId: flowId,
        otp: code
      });
    }
    
    console.log('✅ OTP verified successfully!');
    console.log('👤 User:', verifyResult.user);
    console.log('🆕 Is new user:', verifyResult.isNewUser);
    
    postToNative({ type: 'toast', level: 'success', text: 'Logged In!' });
    postToNative({ type: 'ui:haptic', style: 'success' });
    
    // Analytics
    if (isAppClip) {
      postToAppClip('analytics', {
        event: 'otp_verified',
        data: { 
          method: currentAuthMethod,
          isNewUser: verifyResult.isNewUser
        }
      });
    }
    
    // Show user information (no success status message)
    await showUserInfo();
    
  } catch (error) {
    console.error('❌ Failed to verify OTP:', error);
    setStatus('Verification failed: ' + error.message, 'error');
    postToNative({ type: 'ui:haptic', style: 'error' });
    
    if (isAppClip) {
      postToAppClip('wallet_error', {
        message: 'Verification failed: ' + error.message
      });
    }
  } finally {
    verifyBtn.innerHTML = 'Verify';
    verifyBtn.disabled = false;
  }
});

backBtn.addEventListener('click', () => {
  showSection(loginSection);
  showStatus();
  setStatus('Ready to login', 'info');
  // Clear OTP input
  otpInput.value = '';
  flowId = null;
});

logoutBtn.addEventListener('click', async () => {
  try {
    console.log('🚪 Logging out...');
    
    logoutBtn.innerHTML = '<span class="loading"></span>Logging out...';
    logoutBtn.disabled = true;
    
    await signOut();
    
    // Reset UI
    showSection(loginSection);
    showStatus();
    emailInput.value = '';
    phoneInput.value = '';
    otpInput.value = '';
    flowId = null;
    
    // Clear wallet data
    balanceValue.textContent = '0.00 ETH';
    walletAddress.textContent = '—';
    userEmail.textContent = '—';
    
    setStatus('Successfully logged out', 'success');
    console.log('✅ Logged out');
    postToNative({ type: 'toast', level: 'info', text: 'Logged Out' });
    
  } catch (error) {
    console.error('❌ Logout failed:', error);
    setStatus('Logout failed: ' + error.message, 'error');
  } finally {
    logoutBtn.innerHTML = 'Logout';
    logoutBtn.disabled = false;
  }
});

// Auto-focus and keyboard handling
otpInput.addEventListener('input', (e) => {
  // Auto-verify when 6 digits are entered
  if (e.target.value.length === 6) {
    setTimeout(() => verifyBtn.click(), 100);
  }
});

// Handle Enter key
emailInput.addEventListener('keypress', (e) => {
  if (e.key === 'Enter') {
    sendBtn.click();
  }
});

phoneInput.addEventListener('keypress', (e) => {
  if (e.key === 'Enter') {
    sendBtn.click();
  }
});

otpInput.addEventListener('keypress', (e) => {
  if (e.key === 'Enter') {
    verifyBtn.click();
  }
});

// Handle app visibility change for session restoration
document.addEventListener('visibilitychange', async () => {
  if (!document.hidden && isInitialized) {
    console.log('🔍 App became visible, checking session...');
    try {
      const signedIn = await isSignedIn();
      if (signedIn && !walletSection.classList.contains('active')) {
        console.log('👤 Session restored on visibility change');
        await showUserInfo();
      }
    } catch (error) {
      console.log('Could not check session on visibility change:', error);
    }
  }
});

if (inWebView) {
  postToNative({ type: 'ready' });
}

console.log('🏁 Ready - waiting for CDP initialization...');

// Initialize auth method selection (default to email)
selectAuthMethod('email'); 