// ============================================
// SUPABASE CONFIG
// ============================================
const SUPABASE_URL = window.ENV?.MYSHOPSUPABASE_URL ;
const SUPABASE_ANON_KEY = window.ENV?.MYSHOPSUPABASE_ANON_KEY ;

// ============================================
// GOOGLE CLIENT ID
// ============================================
const GOOGLE_CLIENT_ID = '232326133215-rp3afh4i2raqga1aff78g6f814c40m90.apps.googleusercontent.com';

function getSB() {
    if (window._sb) return window._sb;
    if (window.supabase?.createClient) {
        window._sb = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
            auth: { persistSession: true }
        });
        return window._sb;
    }
    return null;
}

// ✅ FIX: Safe URL param reader (was calling getUrlParams() which may not exist)
function safeGetUrlParams() {
    try {
        if (typeof getUrlParams === 'function') return getUrlParams() || {};
        const p = new URLSearchParams(window.location.search);
        const out = {};
        p.forEach((v, k) => { out[k] = v; });
        return out;
    } catch (e) {
        return {};
    }
}

// ============================================
// ⭐ NEW — SESSION HELPERS (sessionToken is the only identity)
// The server derives business_id from the session token's SHA-256 hash.
// The client NEVER sends or stores a business id.
// ============================================
function getSessionToken() {
    try {
        return localStorage.getItem('sessionToken')
            || localStorage.getItem('rememberMeSessionToken')
            || null;
    } catch (_) { return null; }
}

async function callAuth(action, payload = {}) {
    const token = getSessionToken();
    return callAuthFunction(action, { ...payload, sessionToken: token });
}

// Validate a stored session token on the login page. Returns
// { ok: true, user } on success, or { ok: false, deviceLimit, reason } on failure.
async function validateStoredSession() {
    const token = getSessionToken();
    if (!token) return { ok: false, reason: null };

    try {
        const v = await callAuthFunction('verify', {
            sessionToken: token,
            deviceFingerprint: await getDeviceFingerprint()
        });
        if (v.success) return { ok: true, user: v.data.userData };

        // Server revoked the session if the device wasn't registered.
        // That's a legitimate "device no longer authorized" state.
        return {
            ok: false,
            deviceLimit: !!v.data?.deviceLimit,
            reason: v.data?.deviceLimit ? '4' : '2'
        };
    } catch (_) {
        return { ok: false, reason: '1' };
    }
}

async function getDeviceFingerprint() {
    const traits = [];
    traits.push(navigator.userAgent);
    traits.push(navigator.language);
    traits.push(navigator.languages ? navigator.languages.join(',') : '');
    try {
        traits.push(Intl.DateTimeFormat().resolvedOptions().timeZone);
    } catch (e) {
        traits.push(new Date().getTimezoneOffset());
    }
    traits.push(screen.colorDepth);
    traits.push(`${screen.width}x${screen.height}`);
    traits.push(window.devicePixelRatio || 1);
    if (navigator.hardwareConcurrency) traits.push(navigator.hardwareConcurrency);
    if (navigator.deviceMemory) traits.push(navigator.deviceMemory); 
    if (navigator.maxTouchPoints) traits.push(navigator.maxTouchPoints);
    const stringToHash = traits.join('|');
    const encoder = new TextEncoder();
    const data = encoder.encode(stringToHash);
    const hashBuffer = await crypto.subtle.digest('SHA-256', data);
    const hashArray = Array.from(new Uint8Array(hashBuffer));
    const hashHex = hashArray.map(b => b.toString(16).padStart(2, '0')).join('');
    return 'DEV_' + hashHex.substring(0, 16); 
}

// ⚠️ DEPRECATED — do not call from the login page anymore.
// This function calls Supabase RPCs directly with a businessId, which the
// server no longer hands to the client. Device-limit + device-registration
// now happen server-side inside `login` / `google_login` / `verify`.
// Kept only so any legacy page that still references it doesn't crash.
async function enforceDeviceLimit(client, businessId, businessInfo, errorEl, btn, resetBtnHTML, retryCallback) {
    console.warn('enforceDeviceLimit() is deprecated — device limit is enforced server-side now. Skipping.');
    return true;
}

// ============================================
// 🔓 FORCE LOGOUT ALL OTHER DEVICES
// Server derives business_id from the challenge row.
// Client only sends deviceChallengeToken.
// ============================================
async function forceLogoutAllDevices() {
    const deviceChallengeToken = window._deviceLimitChallenge;

    console.log('🔍 Force Logout — starting', { hasChallenge: !!deviceChallengeToken });

    if (!deviceChallengeToken) {
        alert('⚠️ Session expired. Please log out and log in again to reset your devices.');
        return;
    }

    const buttons = document.querySelectorAll('#loginError button');
    buttons.forEach(b => {
        b.disabled = true;
        b.style.opacity = '0.6';
    });
    if (buttons[0]) {
        buttons[0].innerHTML =
            '<i class="fas fa-spinner fa-spin"></i> Logging out devices...';
    }

    try {
        const result = await callAuthFunction('force_logout_devices', {
            deviceChallengeToken
        });

        if (!result.success) {
            const errMsg =
                result.data?.error ||
                `HTTP ${result.status || 'error'}`;
            console.error('❌ Force logout failed:', errMsg);
            alert(`❌ Failed to log out devices: ${errMsg}`);
            buttons.forEach(b => { b.disabled = false; b.style.opacity = '1'; });
            if (buttons[0]) {
                buttons[0].innerHTML = '🔓 Log Out All Other Devices & Sign In';
            }
            return;
        }

        console.log('✅ Devices + sessions cleared');

        try {
            localStorage.removeItem('sessionToken');
            localStorage.removeItem('rememberMeSessionToken');
            localStorage.removeItem('rememberedUser');
        } catch (e) { /* ignore */ }

        if (buttons[0]) {
            buttons[0].innerHTML = '✅ Devices cleared! Signing you in...';
        }

        delete window._deviceLimitChallenge;
        delete window._deviceLimitBusinessId;

        setTimeout(() => {
            console.log('🔄 Retrying login callback...');
            if (typeof window._deviceLimitRetryCallback === 'function') {
                window._deviceLimitRetryCallback();
            } else {
                window.location.reload();
            }
        }, 800);

    } catch (err) {
        console.error('❌ Force logout unexpected error:', err);
        alert('⚠️ Something went wrong. Please try again.');
        buttons.forEach(b => { b.disabled = false; b.style.opacity = '1'; });
        if (buttons[0]) {
            buttons[0].innerHTML = '🔓 Log Out All Other Devices & Sign In';
        }
    }
}

// ============================================
// VIEW SWITCHING
// ============================================
function showView(viewId) {
    document.querySelectorAll('.auth-view').forEach(v => v.classList.remove('active'));
    const view = document.getElementById(viewId);
    if (view) view.classList.add('active');
}

// ============================================
// PASSWORD TOGGLE
// ============================================
function togglePasswordVisibility(inputId, btn) {
    const input = document.getElementById(inputId);
    const icon = btn.querySelector('i');
    if (!input) return;
    if (input.type === 'password') {
        input.type = 'text';
        icon.classList.replace('fa-eye', 'fa-eye-slash');
    } else {
        input.type = 'password';
        icon.classList.replace('fa-eye-slash', 'fa-eye');
    }
}

// ============================================
// MODAL
// ============================================
function showModal(message, type = 'warning', title = 'Notice') {
    const modal = document.getElementById('authMessageModal');
    const icon = document.getElementById('modalIcon');
    const titleEl = document.getElementById('modalTitle');
    const textEl = document.getElementById('modalText');

    icon.className = 'modal-icon ' + type;
    const iconMap = { warning: 'fa-exclamation-triangle', danger: 'fa-times-circle', success: 'fa-check-circle', info: 'fa-info-circle' };
    icon.innerHTML = `<i class="fas ${iconMap[type] || iconMap.warning}"></i>`;
    titleEl.textContent = title;
    textEl.innerHTML = message;
    modal.style.display = 'flex';
}

function closeModal() {
    document.getElementById('authMessageModal').style.display = 'none';
}

// ============================================
// SESSION TOKEN HELPERS
// ============================================

function generateSessionToken(data) {
    const REMEMBER_ME_TOKEN_TTL_MS = 30 * 24 * 60 * 60 * 1000;
    const tokenPayload = {
        ...data,
        createdAt: new Date().toISOString(),
        expiresAt: new Date(Date.now() + REMEMBER_ME_TOKEN_TTL_MS).toISOString(),
        nonce: Math.random().toString(36).slice(2) + Math.random().toString(36).slice(2)
    };
    return btoa(encodeURIComponent(JSON.stringify(tokenPayload)));
}

function storeSessionToken(token, userData) {
    try {
        localStorage.setItem('sessionToken', token);
        localStorage.setItem('rememberMeSessionToken', token);
        if (userData) {
            localStorage.setItem('rememberedUser', JSON.stringify(userData));
        }
    } catch (e) {
        console.warn('Could not store session token:', e);
    }
}

function clearSessionToken() {
    try {
        localStorage.removeItem('sessionToken');
        localStorage.removeItem('rememberedUser');
        localStorage.removeItem('rememberMeSessionToken');
    } catch (e) {
        console.warn('Could not clear session token:', e);
    }
}

// ============================================
// SMART REDIRECT BUILDER
// ✅ FIX: prefer business slug (public, non-secret) over name
// The server scrubs business_info.id but keeps slug + name.
// ============================================

function buildRedirectUrl({
    username,
    role,
    userId,
    businessId,           // kept for back-compat, no longer required
    businessInfo,
    provider = 'email',
    redirectType = 'pricing',
    returnTo = null
}) {
    const lang = localStorage.getItem('language') || 'en';
    const biz = businessInfo || window.businessInfo || null;

    // ✅ slug → name → fallback
    const businessName = (
        biz?.slug ||
        biz?.name ||
        biz?.business_name ||
        'shop'
    )
        .toLowerCase()
        .replace(/\s+/g, '-');

    let basePath = '/';
    if (redirectType === 'pricing')     basePath = '/pricing/';
    else if (redirectType === 'setup')  basePath = '/setup/';
    else if (redirectType === 'shop')   basePath = '/shop/';

    const params = new URLSearchParams();

    params.set('lang', lang);
    params.set('business', businessName);

    if (redirectType === 'shop') {
        params.set('source', 'login');
    }

    if (redirectType === 'setup') {
        params.set('step', 'business');
        params.set('source', 'login');
    }

    if (redirectType === 'pricing') {
        params.set('from', 'login');
    }

    if (returnTo) {
        params.set('return_to', returnTo);
    }

    params.set('t', Date.now());

    const finalUrl = `${basePath}?${params.toString()}`;
    console.log('🔗 Redirect URL:', finalUrl);
    return finalUrl;
}

async function processGoogleCredential(credential) {
    window._lastGoogleCredential = credential;

    if (!credential || typeof credential !== 'string') {
        showModal('Missing Google credential. Please try again.', 'danger');
        resetGoogleButtons();
        return;
    }

    try {
        let fingerprint = null;
        try {
            fingerprint = await getDeviceFingerprint();
        } catch (fpErr) {
            console.warn('Fingerprint generation failed, continuing without it:', fpErr);
        }

        const result = await callAuthFunction('google_login', {
            credential,
            deviceFingerprint: fingerprint
        });

        const data = result.data || {};
        const errorEl = document.getElementById('loginError');

        if (!result.success) {

            // ─── New Google user ───
            if (data.isNewUser) {
                localStorage.setItem('pendingGoogleUser', JSON.stringify(data.userData));
                localStorage.setItem('pendingSignupEmail', data.userData.email);

                const redirectUrl = buildRedirectUrl({
                    username: data.userData.username,
                    role: 'administrator',
                    userId: null,
                    businessId: null,
                    businessInfo: null,
                    provider: 'google',
                    redirectType: 'setup',
                    returnTo: 'google'
                });

                window.location.href = redirectUrl + '&email=' + encodeURIComponent(data.userData.email);
                return;
            }

            // ─── Device limit ───
            // ✅ FIX: server no longer sends businessId. Only the challenge token
            // is needed — force_logout_devices derives business_id from it.
            if (data.deviceLimit) {
                window._deviceLimitChallenge = data.deviceChallengeToken || null;
                window._deviceLimitRetryCallback = () => {
                    if (window._lastGoogleCredential) {
                        processGoogleCredential(window._lastGoogleCredential);
                    } else {
                        window.location.reload();
                    }
                };

                showModal(
                    `Device limit reached. Your plan allows ${data.maxDevices} device${data.maxDevices > 1 ? 's' : ''}.`,
                    'warning'
                );

                const upgradeUrl = buildRedirectUrl({
                    username: data.userData?.username || '',
                    role: data.userData?.role || 'administrator',
                    userId: data.userData?.userId || '',
                    businessId: null,
                    businessInfo: null,
                    provider: 'google',
                    redirectType: 'pricing',
                    returnTo: 'login'
                });

                if (errorEl) {
                    errorEl.innerHTML = `
                        ❌ <strong>Device Limit Reached!</strong><br><br>
                        Your plan allows <strong>${data.maxDevices} device${data.maxDevices > 1 ? 's' : ''}</strong>.<br><br>
                        <button type="button" onclick="forceLogoutAllDevices()" style="background:#ef4444;color:white;border:none;padding:11px 16px;border-radius:8px;cursor:pointer;font-weight:600;width:100%;margin-bottom:8px;font-size:14px;">
                            🔓 Log Out All Other Devices &amp; Sign In
                        </button>
                        <button type="button" onclick="window.location.href='${upgradeUrl}'" style="background:#3b82f6;color:white;border:none;padding:11px 16px;border-radius:8px;cursor:pointer;font-weight:600;width:100%;font-size:14px;">
                            👑 Upgrade Plan for More Devices
                        </button>
                    `;
                    errorEl.classList.remove('hidden');
                }

                resetGoogleButtons();
                return;
            }

            // ─── Google account mismatch ───
            if (data.error === 'Google account mismatch') {
                showModal(
                    'This Google account is not linked to your app account. ' +
                    'Sign in with the Google account you originally used, or reset your password.',
                    'danger'
                );
                resetGoogleButtons();
                return;
            }

            // ─── Invalid / expired Google token ───
            if (result.status === 401) {
                showModal('Google sign-in failed. Please try again.', 'danger');
                resetGoogleButtons();
                return;
            }

            // ─── License expired / requires upgrade ───
            // ✅ FIX: pass data.businessInfo through so buildRedirectUrl can use slug
            if (data.requiresUpgrade) {
                if (data.sessionToken) {
                    try {
                        localStorage.setItem('sessionToken', data.sessionToken);
                        localStorage.setItem('setup_completed', 'true');
                        localStorage.setItem('loginMethod', 'google');
                    } catch (_) {}
                }
                if (data.businessInfo) {
                    try {
                        window.businessInfo = data.businessInfo;
                        if (data.businessInfo.license_plan)   localStorage.setItem('licensePlan', data.businessInfo.license_plan);
                        if (data.businessInfo.license_status) localStorage.setItem('licenseStatus', data.businessInfo.license_status);
                    } catch (_) {}
                }

                showModal(data.error || 'License issue. Redirecting...', 'warning');

                const pricingRedirectUrl = buildRedirectUrl({
                    username: data.userData?.username || '',
                    role: data.userData?.role || 'administrator',
                    userId: data.userData?.userId || '',
                    businessId: null,
                    businessInfo: data.businessInfo || null,   // ← was null
                    provider: 'google',
                    redirectType: 'pricing',
                    returnTo: 'google'
                });

                resetGoogleButtons();
                setTimeout(() => { window.location.href = pricingRedirectUrl; }, 2000);
                return;
            }

            // ─── Anything else ───
            showModal(data.error || 'Google login failed. Please try again.', 'danger');
            resetGoogleButtons();
            return;
        }

        // ─── SUCCESS ───
        const { sessionToken, userData, businessInfo } = result.data;

        if (!sessionToken || !userData) {
            console.error('google_login returned success but missing sessionToken/userData', result);
            showModal('Login succeeded but session data is missing. Please contact support.', 'danger');
            resetGoogleButtons();
            return;
        }

        localStorage.setItem('sessionToken', sessionToken);
        localStorage.setItem('setup_completed', 'true');
        localStorage.setItem('loginMethod', 'google');

        if (businessInfo?.license_plan) {
            localStorage.setItem('licensePlan', businessInfo.license_plan);
            localStorage.setItem('licenseStatus', businessInfo.license_status);
        }

        delete window._lastGoogleCredential;

        const redirectUrl = buildRedirectUrl({
            username: userData.username,
            role: userData.role,
            userId: userData.userId,
            businessId: null,
            businessInfo: businessInfo,
            provider: 'google',
            redirectType: 'shop',
            returnTo: 'google'
        });

        console.log('🔗 Redirecting to shop:', redirectUrl);
        window.location.href = redirectUrl;

    } catch (error) {
        console.error('❌ Process error:', error);
        showModal('An error occurred. Please try again.', 'danger');
        resetGoogleButtons();
    }
}

function showGoogleError(msg) {
    const errorEl = document.getElementById('loginError');
    if (errorEl) {
        errorEl.textContent = msg;
        errorEl.classList.remove('hidden');
    }
}
function resetGoogleButtons() {
    ['googleLoginBtn', 'googlesignupBtn'].forEach(btnId => {
        const btn = document.getElementById(btnId);
        if (btn) {
            btn.style.opacity = '1';
            btn.style.pointerEvents = 'auto';
            btn.innerHTML = '<i class="fab fa-google" style="color: #4285f4;"></i> Continue with Google';
        }
    });
}

// ============================================
// GOOGLE SIGN-IN — unified entry point
// ============================================
function initGoogleSignIn() {
  const isElectron =
    (window.IS_ELECTRON === true) &&
    window.desktopApp &&
    typeof window.desktopApp.startGoogleLogin === 'function';

  if (isElectron) {
    console.log('🖥️ Electron detected — using system-browser Google flow');
    initGoogleSignInElectron();
  } else {
    console.log('🌐 Browser detected — using GIS iframe button');
    initGoogleSignInWeb();
  }
}

function initGoogleSignInWeb() {
  if (typeof google === 'undefined' || !google.accounts) {
    console.warn('Google Identity Services not loaded yet, retrying…');
    return setTimeout(initGoogleSignInWeb, 500);
  }

  try {
    google.accounts.id.initialize({
      client_id: GOOGLE_CLIENT_ID,
      callback: handleGoogleCredentialResponse,
      auto_select: false,
      cancel_on_tap_outside: false,
    });

    ['googleLoginBtn', 'googlesignupBtn'].forEach((btnId) => {
      const btn = document.getElementById(btnId);
      if (!btn) return;

      btn.style.display = 'none';

      const wrapper = document.createElement('div');
      wrapper.className = 'google-button-wrapper';
      wrapper.style.width = '100%';
      wrapper.style.display = 'flex';
      wrapper.style.justifyContent = 'center';
      btn.parentNode.insertBefore(wrapper, btn);

      google.accounts.id.renderButton(wrapper, {
        type: 'standard',
        shape: 'pill',
        theme: 'outline',
        text: 'continue_with',
        size: 'large',
        logo_alignment: 'left',
        width: 400,
      });
    });

    try { google.accounts.id.prompt(); } catch (_) { /* ignore */ }

    console.log('✅ Web Google Sign-In initialized');
  } catch (e) {
    console.error('Web Google Sign-In init failed:', e);
  }
}

function initGoogleSignInElectron() {
  console.log('🖥️ Electron Google sign-in path active');

  const unsubscribe = window.desktopApp.onGoogleLoginResult(({ credential, error }) => {
    try { unsubscribe(); } catch (_) {}
    setGoogleButtonsBusy(false);

    if (error) {
      showModal(`Google sign-in failed: ${error}`, 'danger');
      return;
    }
    if (!credential) {
      showModal('Google sign-in was cancelled or did not complete.', 'warning');
      return;
    }

    handleGoogleCredentialResponse({ credential });
  });

  ['googleLoginBtn', 'googlesignupBtn'].forEach((btnId) => {
    const btn = document.getElementById(btnId);
    if (!btn) return;

    const fresh = btn.cloneNode(true);
    btn.parentNode.replaceChild(fresh, btn);

    fresh.addEventListener('click', async (e) => {
      e.preventDefault();
      setGoogleButtonsBusy(true);
      try {
        await window.desktopApp.startGoogleLogin();
      } catch (err) {
        console.error('startGoogleLogin failed:', err);
        setGoogleButtonsBusy(false);
        showModal('Could not open the Google sign-in window. Please try again.', 'danger');
      }
    });
  });
}

function setGoogleButtonsBusy(busy) {
  ['googleLoginBtn', 'googlesignupBtn'].forEach((btnId) => {
    const btn = document.getElementById(btnId);
    if (!btn) return;
    btn.style.opacity = busy ? '0.5' : '1';
    btn.style.pointerEvents = busy ? 'none' : 'auto';
    btn.innerHTML = busy
      ? '<i class="fas fa-spinner fa-spin"></i> Waiting for Google…'
      : '<i class="fab fa-google" style="color: #ea4335;"></i> Google';
  });
}

function handleGoogleCredentialResponse(response) {
  console.log('🔑 Google credential received (source:',
    window.IS_ELECTRON ? 'Electron deep link' : 'GIS iframe', ')');

  setGoogleButtonsBusy(true);

  try {
    const credential = response?.credential;
    if (!credential || typeof credential !== 'string') {
      throw new Error('No credential returned from Google');
    }

    window._lastGoogleCredential = credential;
    processGoogleCredential(credential);
  } catch (error) {
    console.error('❌ Google login error:', error);
    showGoogleError('An error occurred. Please try again.');
    resetGoogleButtons();
  }
}

// ============================================
// COMPLETE LOGIN FUNCTION (Email/Password)
// ============================================
async function handleLogin(e) {
    e.preventDefault();

    const username = document.getElementById('loginUsername').value.trim();
    const password = document.getElementById('loginPassword').value;
    const role = document.getElementById('loginRole').value;
    const rememberMe = document.getElementById('rememberMe').checked;
    const errorEl = document.getElementById('loginError');
    const btn = document.getElementById('loginBtn');

    if (!username) {
        errorEl.textContent = translate('enter_username_error', 'Please enter your username.');
        errorEl.classList.remove('hidden');
        return;
    }
    if (!password) {
        errorEl.textContent = translate('enter_password_error', 'Please enter your password.');
        errorEl.classList.remove('hidden');
        return;
    }

    btn.disabled = true;
    btn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Logging in...';
    errorEl.classList.add('hidden');

    const client = getSB();
    if (!client) {
        errorEl.textContent = '⚠️ Cannot connect to database. Check your internet connection and try again.';
        errorEl.classList.remove('hidden');
        btn.disabled = false;
        btn.innerHTML = '<span>Sign In</span> <i class="fas fa-arrow-right"></i>';
        return;
    }

    try {
        const result = await callAuthFunction('login', {
            username,
            password,
            role,
            rememberMe,
            deviceFingerprint: await getDeviceFingerprint()
        });

        if (!result.success) {
            const { data } = result;

            // ─── Device limit ───
            // ✅ FIX: server no longer sends businessId. Only challenge token needed.
            if (data.deviceLimit) {
                window._deviceLimitChallenge = data.deviceChallengeToken || null;
                window._deviceLimitRetryCallback = () => handleLogin(e);

                showModal(
                    `Device limit reached. Your plan allows ${data.maxDevices} device${data.maxDevices > 1 ? 's' : ''}.`,
                    'warning'
                );

                const upgradeUrl = buildRedirectUrl({
                    username,
                    role,
                    userId: data.userData?.userId || '',
                    businessId: null,
                    businessInfo: null,
                    provider: 'email',
                    redirectType: 'pricing',
                    returnTo: 'login'
                });

                errorEl.innerHTML = `
                    ❌ <strong>Device Limit Reached!</strong><br><br>
                    Your plan allows <strong>${data.maxDevices} device${data.maxDevices > 1 ? 's' : ''}</strong>.<br><br>
                    <button type="button" onclick="forceLogoutAllDevices()" style="background:#ef4444;color:white;border:none;padding:11px 16px;border-radius:8px;cursor:pointer;font-weight:600;width:100%;margin-bottom:8px;font-size:14px;">
                        🔓 Log Out All Other Devices &amp; Sign In
                    </button>
                    <button type="button" onclick="window.location.href='${upgradeUrl}'" style="background:#3b82f6;color:white;border:none;padding:11px 16px;border-radius:8px;cursor:pointer;font-weight:600;width:100%;font-size:14px;">
                        👑 Upgrade Plan for More Devices
                    </button>
                `;
                errorEl.classList.remove('hidden');
                btn.disabled = false;
                btn.innerHTML = '<span>Sign In</span> <i class="fas fa-arrow-right"></i>';
                return;
            }

            // ─── License expired / requires upgrade ───
            // ✅ FIX: pass data.businessInfo through so buildRedirectUrl can use slug
            if (data.requiresUpgrade) {
                if (data.sessionToken) {
                    try {
                        localStorage.setItem('sessionToken', data.sessionToken);
                        localStorage.setItem('setup_completed', 'true');
                        localStorage.setItem('loginMethod', 'email');
                    } catch (_) {}
                }
                if (data.businessInfo) {
                    try {
                        window.businessInfo = data.businessInfo;
                        if (data.businessInfo.license_plan)   localStorage.setItem('licensePlan', data.businessInfo.license_plan);
                        if (data.businessInfo.license_status) localStorage.setItem('licenseStatus', data.businessInfo.license_status);
                    } catch (_) {}
                }

                errorEl.innerHTML = data.error || 'License issue. Redirecting...';
                errorEl.classList.remove('hidden');

                const pricingRedirectUrl = buildRedirectUrl({
                    username,
                    role,
                    userId: data.userData?.userId || '',
                    businessId: null,
                    businessInfo: data.businessInfo || null,   // ← was null
                    provider: 'email',
                    redirectType: 'pricing',
                    returnTo: 'login'
                });

                setTimeout(() => {
                    window.location.href = pricingRedirectUrl;
                }, 2000);
                btn.disabled = false;
                btn.innerHTML = '<span>Sign In</span> <i class="fas fa-arrow-right"></i>';
                return;
            }

            // Other errors
            errorEl.textContent = data.error || 'Login failed. Please try again.';
            errorEl.classList.remove('hidden');
            btn.disabled = false;
            btn.innerHTML = '<span>Sign In</span> <i class="fas fa-arrow-right"></i>';
            return;
        }

        const { sessionToken, userData, businessInfo } = result.data;

        if (!sessionToken || !userData) {
            console.error('login returned success but missing sessionToken/userData', result);
            errorEl.textContent = 'Login succeeded but session data is missing. Please try again.';
            errorEl.classList.remove('hidden');
            btn.disabled = false;
            btn.innerHTML = '<span>Sign In</span> <i class="fas fa-arrow-right"></i>';
            return;
        }

        try {
            localStorage.removeItem('rememberMeSessionToken');
            localStorage.removeItem('rememberedUser');
        } catch (_) { /* ignore */ }

        if (rememberMe) {
            storeSessionToken(sessionToken, userData);
        } else {
            localStorage.setItem('sessionToken', sessionToken);
        }

        localStorage.setItem('setup_completed', 'true');
        localStorage.setItem('loginMethod', userData.provider || 'email');

        if (businessInfo?.license_plan) {
            localStorage.setItem('licensePlan', businessInfo.license_plan);
            localStorage.setItem('licenseStatus', businessInfo.license_status);
        }

        const redirectUrl = buildRedirectUrl({
            username: userData.username,
            role: userData.role,
            userId: userData.userId,
            businessId: null,
            businessInfo: businessInfo,
            provider: userData.provider || 'email',
            redirectType: 'shop',
            returnTo: 'login'
        });

        console.log('🔗 Redirecting to shop:', redirectUrl);
        await new Promise(resolve => setTimeout(resolve, 200));
        window.location.href = redirectUrl;

    } catch (err) {
        console.error('❌ Unexpected login error:', err);
        errorEl.textContent = '⚠️ Something went wrong. Please refresh the page and try again.';
        errorEl.classList.remove('hidden');
        btn.disabled = false;
        btn.innerHTML = '<span>Sign In</span> <i class="fas fa-arrow-right"></i>';
    }
}

// ============================================
// SIGNUP
// ============================================
async function handleSignup(e) {
    e.preventDefault();
    const email = document.getElementById('signupEmail').value.trim();
    if (!email) {
        showModal('Please enter your email.', 'warning');
        return;
    }

    localStorage.setItem('pendingSignupEmail', email);

    const redirectUrl = buildRedirectUrl({
        username: email.split('@')[0],
        role: 'administrator',
        userId: null,
        businessId: null,
        businessInfo: null,
        provider: 'email',
        redirectType: 'setup',
        returnTo: 'signup'
    });

    console.log('🔗 Redirecting to setup:', redirectUrl);

    const finalUrl = redirectUrl + '&email=' + encodeURIComponent(email);
    window.location.href = finalUrl;
}

// ============================================
// FORGOT PASSWORD
// ============================================
let lastResetEmail = '';

async function handleForgot(e) {
    e.preventDefault();
    const email = document.getElementById('forgotEmail').value.trim();
    const btn = document.getElementById('forgotBtn');

    if (!email || !email.includes('@')) {
        showModal('Please enter a valid email address.', 'warning');
        return;
    }

    btn.disabled = true;
    btn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Processing...';

    try {
        lastResetEmail = email;
        localStorage.setItem('resetEmail', email);

        const redirectUrl = '/reset-your-password/?email=' + encodeURIComponent(email) + '&source=login&t=' + Date.now();

        console.log('🔗 Redirecting to reset password:', redirectUrl);
        await new Promise(resolve => setTimeout(resolve, 500));
        window.location.href = redirectUrl;

    } catch (err) {
        console.error('Error:', err);
        showModal('An error occurred. Please try again.', 'danger', 'Error');
        btn.disabled = false;
        btn.innerHTML = '<span>Send Reset Link</span> <i class="fas fa-paper-plane"></i>';
    }
}

async function resendResetLink() {
    if (!lastResetEmail) return;
    document.getElementById('forgotEmail').value = lastResetEmail;
    showView('forgot-view');
}

// ============================================
// INIT
// ============================================
document.addEventListener('DOMContentLoaded', () => {
    console.log('📄 Page loaded, initializing...');

    const urlParams = new URLSearchParams(window.location.search);
    const loginReason = urlParams.get('singaginpls');
    const loginReasonMessages = {
        '1': 'Your session could not be restored. Please sign in again.',
        '2': 'Your saved login session was rejected or expired. Please sign in again.',
        '3': 'Your business license could not be validated. Please sign in again.',
        '4': 'This device is no longer authorized. Please sign in again.',
        '5': 'Your business information could not be loaded. Please sign in again.'
    };
    if (loginReasonMessages[loginReason]) {
        const loginError = document.getElementById('loginError');
        if (loginError) {
            loginError.textContent = loginReasonMessages[loginReason];
            loginError.classList.remove('hidden');
        }
        console.warn(`Login redirect reason ${loginReason}: ${loginReasonMessages[loginReason]}`);
    }

    if (urlParams.get('signup') === '1') {
        showView('signup-view');
        const preEmail = urlParams.get('email');
        if (preEmail) document.getElementById('signupEmail').value = preEmail;
    }

    if (urlParams.get('redirect') === 'pricing') {
        localStorage.setItem('redirectAfterLogin', 'pricing');
    } else if (urlParams.get('redirect') === 'setup') {
        localStorage.setItem('redirectAfterLogin', 'setup');
    }

    // Initialize Google Sign-In
    if (typeof google !== 'undefined' && google.accounts) {
        initGoogleSignIn();
    } else {
        console.log('Waiting for Google Identity Services...');
        const checkGoogle = setInterval(() => {
            if (typeof google !== 'undefined' && google.accounts) {
                clearInterval(checkGoogle);
                initGoogleSignIn();
            }
        }, 500);

        setTimeout(() => {
            clearInterval(checkGoogle);
            console.warn('Google Identity Services failed to load');
        }, 10000);
    }

    // ✅ FIX: Validate stored sessionToken server-side instead of calling
    // getSB().auth.getSession() — that's Supabase auth, unrelated to our
    // custom `user_sessions` table, so it always returned null.
    (async () => {
        const result = await validateStoredSession();

        if (result.ok) {
            console.log('✅ Valid session token found, redirecting...');
            const redirect = localStorage.getItem('redirectAfterLogin') || 'shop';
            if (redirect === 'pricing') window.location.href = '/pricing/';
            else if (redirect === 'setup') window.location.href = '/setup/';
            else window.location.href = '/shop/?source=session_restore';
            return;
        }

        // No token at all → just stay on login
        if (!result.reason) return;

        // Token existed but was invalid/revoked/device-not-authorized
        clearSessionToken();
        if (result.deviceLimit) {
            const dr = localStorage.getItem('deviceLimitReason');
            const d = dr ? JSON.parse(dr) : null;
            if (d) {
                showModal(
                    `Device limit reached. Your plan allows ${d.maxDevices} device${d.maxDevices > 1 ? 's' : ''}.`,
                    'warning'
                );
            }
        }
        const loginError = document.getElementById('loginError');
        if (loginError && loginReasonMessages[result.reason]) {
            loginError.textContent = loginReasonMessages[result.reason];
            loginError.classList.remove('hidden');
        }
        localStorage.removeItem('deviceLimitReason');
    })();
});

// Close modal on outside click
document.getElementById('authMessageModal').addEventListener('click', function(e) {
    if (e.target === this) closeModal();
});

console.log('✅ Auth system initialized with fixed redirects  v5.7.0 (session-only)');

// ============================================
// DEVICE BACKUP RESTORATION
// ============================================
async function restoreDeviceBackup() {
    try {
        const client = getSB();
        if (!client) {
            console.warn('⚠️ Cannot restore backup - no database connection');
            return { success: false, message: 'Database not connected' };
        }

        let userId = null;
        try {
            if (typeof getcurrentUserId === 'function') {
                userId = await getcurrentUserId();
            }
        } catch (_) { /* ignore */ }
        if (!userId) userId = localStorage.getItem('currentUserId');

        if (!userId) {
            console.warn('⚠️ Cannot restore backup - no user ID found');
            return { success: false, message: 'No user ID found' };
        }

        console.log('📥 Checking for backup for user:', userId);

        const { data: backup, error } = await client.rpc('get_user_backup_secure', {
            p_user_id: userId
        });

        if (error || !backup) {
            console.log('ℹ️ No backup found for this user');
            return { success: false, message: 'No backup found' };
        }

        const backupData = backup.data || {};
        let restoredCount = 0;

        for (const [key, value] of Object.entries(backupData)) {
            try {
                const stringValue = typeof value === 'object' ? JSON.stringify(value) : String(value);
                localStorage.setItem(key, stringValue);
                restoredCount++;
            } catch (e) {
                console.warn(`⚠️ Could not restore key: ${key}`);
            }
        }

        console.log(`✅ Restored ${restoredCount} items from backup securely`);
        console.log('📅 Backup from:', backup.created_at);

        return {
            success: true,
            restoredCount,
            backupDate: backup.created_at,
            deviceInfo: backup.device_info
        };

    } catch (error) {
        console.error('❌ Restore failed:', error.message);
        return { success: false, error: error.message };
    }
}