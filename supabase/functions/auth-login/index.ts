import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import bcrypt from "npm:bcryptjs@2.4.3";
// ============================================
// CORS
// ============================================
const ALLOWED_ORIGINS = new Set([
  "https://invent.suctech.store",
  "https://stocksalesapp.store",
  "https://www.stocksalesapp.store",
  "http://localhost:5500"
]);
function corsFor(req) {
  const origin = req.headers.get("origin") ?? "";
  if (!origin) return {};
  if (!ALLOWED_ORIGINS.has(origin)) return null;
  return {
    "Access-Control-Allow-Origin": origin,
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type, Authorization",
    "Vary": "Origin"
  };
}
// ============================================
// 🔒 FIX — Response scrubbers
// The client must NEVER see the business id. These helpers remove it
// from every response payload before it leaves the server.
// ============================================
function scrubBusinessInfo(biz) {
  if (!biz || typeof biz !== "object") return biz;
  const { id, business_id, ...rest } = biz;
  return rest;
}
function stripBusinessIdFromUserData(ud) {
  if (!ud || typeof ud !== "object") return ud;
  const { businessId, business_id, ...rest } = ud;
  return rest;
}
// ============================================
// Crypto / utility helpers
// ============================================
async function sha256Hex(input) {
  const buf = new TextEncoder().encode(input);
  const digest = await crypto.subtle.digest("SHA-256", buf);
  return Array.from(new Uint8Array(digest)).map((b)=>b.toString(16).padStart(2, "0")).join("");
}
async function checkRateLimit(supabase, key, max, windowSeconds) {
  const { data, error } = await supabase.rpc("check_rate_limit", {
    p_key: key,
    p_max: max,
    p_window_seconds: windowSeconds
  });
  if (error) {
    console.error("check_rate_limit failed:", error);
    return false;
  }
  return data === true;
}
async function auditLog(supabase, { businessId, eventType, payload }) {
  if (!businessId) return;
  try {
    await supabase.from("business_events").insert({
      business_id: businessId,
      event_type: eventType,
      payload: {
        ...payload,
        at: new Date().toISOString()
      }
    });
  } catch (e) {
    console.warn("auditLog failed:", e?.message ?? e);
  }
}
async function issueDeviceChallenge(supabase, userId, businessId) {
  const raw = randomToken(32);
  const hash = await sha256Hex(raw);
  const { error } = await supabase.from("device_clear_challenges").insert({
    business_id: businessId,
    user_id: userId,
    challenge_hash: hash,
    expires_at: new Date(Date.now() + 5 * 60 * 1000).toISOString()
  });
  if (error) throw new Error("Failed to issue device challenge: " + error.message);
  return raw;
}
function randomToken(bytes = 32) {
  const arr = new Uint8Array(bytes);
  crypto.getRandomValues(arr);
  return Array.from(arr).map((b)=>b.toString(16).padStart(2, "0")).join("");
}
function getClientIp(req) {
  const cf = req.headers.get("cf-connecting-ip");
  if (cf) return cf.trim();
  const xff = req.headers.get("x-forwarded-for");
  if (xff) return xff.split(",")[0].trim();
  return "0.0.0.0";
}
// ============================================
// Google ID token verification
// ============================================
let googleCertsCache = {
  keys: null,
  fetchedAt: 0
};
async function getGoogleCerts() {
  const now = Date.now();
  if (googleCertsCache.keys && now - googleCertsCache.fetchedAt < 60 * 60 * 1000) {
    return googleCertsCache.keys;
  }
  const res = await fetch("https://www.googleapis.com/oauth2/v3/certs");
  if (!res.ok) throw new Error("Failed to fetch Google certs");
  const jwks = await res.json();
  googleCertsCache = {
    keys: jwks.keys,
    fetchedAt: now
  };
  return jwks.keys;
}
function b64urlToUint8Array(str) {
  str = str.replace(/-/g, "+").replace(/_/g, "/");
  while(str.length % 4)str += "=";
  const bin = atob(str);
  const bytes = new Uint8Array(bin.length);
  for(let i = 0; i < bin.length; i++)bytes[i] = bin.charCodeAt(i);
  return bytes;
}
function b64urlToString(str) {
  return new TextDecoder().decode(b64urlToUint8Array(str));
}
async function verifyGoogleIdToken(idToken, expectedAudience) {
  const parts = idToken.split(".");
  if (parts.length !== 3) throw new Error("Malformed JWT");
  const [headerB64, payloadB64, signatureB64] = parts;
  const header = JSON.parse(b64urlToString(headerB64));
  const payload = JSON.parse(b64urlToString(payloadB64));
  if (header.alg !== "RS256") throw new Error("Unexpected alg");
  if (!header.kid) throw new Error("Missing kid");
  const keys = await getGoogleCerts();
  const jwk = keys.find((k)=>k.kid === header.kid);
  if (!jwk) throw new Error("Signing key not found");
  const cryptoKey = await crypto.subtle.importKey("jwk", jwk, {
    name: "RSASSA-PKCS1-v1_5",
    hash: "SHA-256"
  }, false, [
    "verify"
  ]);
  const signedData = new TextEncoder().encode(`${headerB64}.${payloadB64}`);
  const signature = b64urlToUint8Array(signatureB64);
  const valid = await crypto.subtle.verify("RSASSA-PKCS1-v1_5", cryptoKey, signature, signedData);
  if (!valid) throw new Error("Bad signature");
  const now = Math.floor(Date.now() / 1000);
  if (payload.exp && payload.exp < now) throw new Error("Token expired");
  if (payload.iat && payload.iat > now + 60) throw new Error("Token issued in the future");
  if (payload.aud !== expectedAudience) throw new Error("Audience mismatch");
  if (payload.iss !== "https://accounts.google.com" && payload.iss !== "accounts.google.com") {
    throw new Error("Bad issuer");
  }
  if (!payload.email) throw new Error("No email in token");
  if (payload.email_verified === false) throw new Error("Email not verified by Google");
  return payload;
}
// ============================================
// Device fingerprint
// ============================================
function getDeviceFingerprint(req) {
  const userAgent = req.headers.get("user-agent") || "";
  const ip = getClientIp(req);
  const fingerprint = `${userAgent}|${ip}`;
  let hash = 0;
  for(let i = 0; i < fingerprint.length; i++){
    const char = fingerprint.charCodeAt(i);
    hash = (hash << 5) - hash + char;
    hash = hash & hash;
  }
  return `DEV_${Math.abs(hash).toString(16)}`;
}
// ============================================
// Supabase client (SERVICE ROLE)
// ============================================
function getSupabaseClient() {
  const supabaseUrl = Deno.env.get("SUPABASE_URL") || "";
  const supabaseKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseKey) {
    throw new Error("SUPABASE_SERVICE_ROLE_KEY is missing. Please add it to your Edge Function secrets.");
  }
  return createClient(supabaseUrl, supabaseKey, {
    auth: {
      persistSession: false
    }
  });
}
// ============================================
// Session helpers (tokens stored HASHED)
// ============================================
async function createSession(supabase, { userId, businessId, provider, req, fingerprint, ttlDays = 30 }) {
  const rawToken = randomToken(32);
  const tokenHash = await sha256Hex(rawToken);
  const ua = req.headers.get("user-agent")?.substring(0, 200) || null;
  const ip = getClientIp(req) || null;
  const { error } = await supabase.from("user_sessions").insert({
    token: tokenHash,
    user_id: userId,
    business_id: businessId,
    user_agent: ua,
    ip_address: ip,
    provider,
    device_fingerprint: fingerprint || null,
    expires_at: new Date(Date.now() + ttlDays * 24 * 60 * 60 * 1000).toISOString()
  });
  if (error) throw new Error("Failed to create session: " + error.message);
  return rawToken;
}
// ============================================
// Reset token helpers
// ============================================
async function issueResetToken(supabase, userId, method) {
  const raw = randomToken(32);
  const hash = await sha256Hex(raw);
  const { error } = await supabase.from("password_reset_tokens").insert({
    user_id: userId,
    token_hash: hash,
    method,
    expires_at: new Date(Date.now() + 15 * 60 * 1000).toISOString()
  });
  if (error) throw new Error("Failed to issue reset token: " + error.message);
  return raw;
}
// ============================================
// 🔒 FIX — Session → (user_id, business_id) resolver
// Every action that needs "the caller's business" goes through this.
// The client NEVER supplies the business_id — it's derived from the
// session token, looked up by its SHA-256 hash.
// ============================================
async function resolveSession(supabase, sessionToken) {
  if (!sessionToken || typeof sessionToken !== "string") {
    return {
      error: "Missing session token",
      status: 400
    };
  }
  const tokenHash = await sha256Hex(sessionToken);
  const { data: session, error } = await supabase.from("user_sessions").select("user_id, business_id, device_fingerprint, revoked_at, expires_at").eq("token", tokenHash).maybeSingle();
  if (error || !session) return {
    error: "Invalid session",
    status: 401
  };
  if (session.revoked_at) return {
    error: "Session revoked",
    status: 401
  };
  if (new Date(session.expires_at) < new Date()) return {
    error: "Session expired",
    status: 401
  };
  return {
    session,
    tokenHash
  };
}
// ============================================
// 🔒 DEVICE LIMIT — direct count against business_info.max_devices
// No 7-day window. If count >= max_devices and the caller's fingerprint
// is not already registered → limit reached.
// ============================================
async function checkDeviceLimit(supabase, businessId, fingerprint, maxDevices) {
  const { data: rows, error } = await supabase.from("active_devices").select("device_fingerprint").eq("business_id", businessId);
  if (error) {
    console.error("checkDeviceLimit: active_devices select failed", error);
    // Fail open — don't lock the user out on a DB hiccup
    return {
      overLimit: false,
      currentCount: 0,
      activeFingerprints: []
    };
  }
  const activeFingerprints = (rows || []).map((r)=>r.device_fingerprint).filter(Boolean);
  const currentCount = activeFingerprints.length;
  const isRegistered = fingerprint ? activeFingerprints.includes(fingerprint) : false;
  const max = Number(maxDevices) > 0 ? Number(maxDevices) : 1;
  const overLimit = currentCount >= max && !isRegistered;
  return {
    overLimit,
    currentCount,
    activeFingerprints,
    max
  };
}
// ============================================
// MAIN HANDLER
// ============================================
serve(async (req)=>{
  const cors = corsFor(req);
  if (cors === null) {
    return new Response(JSON.stringify({
      error: "Origin not allowed"
    }), {
      status: 403,
      headers: {
        "Content-Type": "application/json"
      }
    });
  }
  if (req.method === "OPTIONS") return new Response(null, {
    headers: cors
  });
  const jsonResponse = (payload, status = 200)=>new Response(JSON.stringify(payload), {
      status,
      headers: {
        ...cors,
        "Content-Type": "application/json"
      }
    });
  try {
    const supabase = getSupabaseClient();
    const body = await req.json();
    const { action, username, password, role, email, userId, token, provider, googleUser, rememberMe, businessId, newPassword, deviceFingerprint } = body;
    console.log(`📥 Auth request: ${action}`);
    // ============================================
    // ACTION: LOGIN (Email/Password)
    // ============================================
    if (action === "login") {
      if (!username || !password || !role) {
        return jsonResponse({
          success: false,
          error: "Missing required fields"
        }, 400);
      }
      const ip = getClientIp(req);
      if (!await checkRateLimit(supabase, `login:ip:${ip}`, 30, 60)) {
        return jsonResponse({
          success: false,
          error: "Too many login attempts. Try again in a minute."
        }, 429);
      }
      if (!await checkRateLimit(supabase, `login:user:${username.toLowerCase()}`, 10, 60)) {
        return jsonResponse({
          success: false,
          error: "Too many login attempts. Try again in a minute."
        }, 429);
      }
      // Pre-auth lookup — get_user_by_username_secure stays global (no p_business_id)
      const { data: user, error: userError } = await supabase.rpc("get_user_by_username_secure", {
        p_username: username
      });
      const INVALID = "Invalid credentials";
      if (userError || !user || user.role !== role) {
        return jsonResponse({
          success: false,
          error: INVALID
        }, 401);
      }
      const { data: lockRow } = await supabase.from("users").select("failed_login_attempts, locked_until").eq("id", user.id).maybeSingle();
      const lockedUntil = lockRow?.locked_until ? new Date(lockRow.locked_until) : null;
      if (lockedUntil && lockedUntil > new Date()) {
        return jsonResponse({
          success: false,
          error: `Too many attempts. Try again after ${lockedUntil.toLocaleTimeString()}`
        }, 429);
      }
      let isPasswordCorrect = false;
      if (user.password && (user.password.startsWith("$2a$") || user.password.startsWith("$2b$") || user.password.startsWith("$2y$"))) {
        try {
          isPasswordCorrect = await bcrypt.compare(password, user.password);
        } catch (bcryptError) {
          console.error("bcrypt compare error:", bcryptError);
        }
      }
      if (!isPasswordCorrect) {
        const newAttempts = (lockRow?.failed_login_attempts || 0) + 1;
        const lockUntil = newAttempts >= 5 ? new Date(Date.now() + 15 * 60 * 1000).toISOString() : null;
        await supabase.from("users").update({
          failed_login_attempts: newAttempts,
          locked_until: lockUntil
        }).eq("id", user.id);
        await auditLog(supabase, {
          businessId: user.business_id,
          eventType: "auth.login_failed",
          payload: {
            user_id: user.id,
            username: user.username,
            ip,
            attempt: newAttempts,
            locked: !!lockUntil
          }
        });
        return jsonResponse({
          success: false,
          error: INVALID
        }, 401);
      }
      await supabase.from("users").update({
        failed_login_attempts: 0,
        locked_until: null
      }).eq("id", user.id);
      await auditLog(supabase, {
        businessId: user.business_id,
        eventType: "auth.login_succeeded",
        payload: {
          user_id: user.id,
          username: user.username,
          role: user.role,
          ip,
          fingerprint: deviceFingerprint || null
        }
      });
      // ── Business lookup (internal — businessIdResult never leaves the server) ──
      let businessIdResult = user.business_id;
      let businessInfo = null;
      if (!businessIdResult) {
        const { data: bizInfo } = await supabase.from("business_info").select("*").limit(1).maybeSingle();
        if (bizInfo?.id) {
          businessIdResult = bizInfo.id;
          businessInfo = bizInfo;
          await supabase.rpc("update_user_secure", {
            p_id: user.id,
            p_record: {
              business_id: businessIdResult
            },
            p_business_id: businessIdResult
          });
        }
      } else {
        // 🔒 FIX — use direct select (service role, businessIdResult is trusted)
        const { data: bizInfo, error: bizError } = await supabase.from("business_info").select("*").eq("id", businessIdResult).maybeSingle();
        if (bizError) {
          console.error("Error fetching business info:", bizError);
        } else {
          businessInfo = bizInfo;
        }
      }
      const fingerprint = deviceFingerprint || getDeviceFingerprint(req);
      const maxAllowed = Number(businessInfo?.max_devices) > 0 ? Number(businessInfo.max_devices) : 1;
      if (businessIdResult) {
        const { overLimit, currentCount } = await checkDeviceLimit(supabase, businessIdResult, fingerprint, maxAllowed);
        if (overLimit) {
          let deviceChallengeToken = null;
          try {
            deviceChallengeToken = await issueDeviceChallenge(supabase, user.id, businessIdResult);
          } catch (chalErr) {
            console.error("Failed to mint device challenge:", chalErr);
          }
          return jsonResponse({
            success: false,
            error: "Device limit reached",
            deviceLimit: true,
            maxDevices: maxAllowed,
            currentDevices: currentCount,
            deviceChallengeToken,
            userData: {
              username,
              role,
              userId: user.id
            }
          }, 403);
        }
        // Register / refresh this device (idempotent upsert on fingerprint)
        await supabase.rpc("upsert_active_device_secure", {
          p_business_id: businessIdResult,
          p_device_fingerprint: fingerprint,
          p_device_name: req.headers.get("user-agent")?.substring(0, 50) || "Unknown Device",
          p_last_active: new Date().toISOString()
        });
      }
      // 🔒 FIX — sessionData has NO businessId
      const sessionData = {
        userId: user.id,
        username: user.username,
        role: user.role,
        email: user.email || null,
        fullName: user.full_name || user.username,
        isOwner: user.is_owner === true || false,
        provider: "email",
        licensePlan: businessInfo?.license_plan || null,
        licenseStatus: businessInfo?.license_status || null,
        licenseExpires: businessInfo?.license_expires_at || null
      };
      const sessionToken = await createSession(supabase, {
        userId: user.id,
        businessId: businessIdResult,
        provider: "email",
        req,
        fingerprint
      });
      let licenseValid = false;
      let licenseError = "No business found. Please complete setup.";
      if (businessIdResult && businessInfo) {
        const status = String(businessInfo.license_status || "").toLowerCase();
        const hasValidStatus = status === "active" || status === "trial" || status === "trialing";
        if (businessInfo.license_plan && hasValidStatus) {
          const expiresAt = businessInfo.license_expires_at ? new Date(businessInfo.license_expires_at) : null;
          if (expiresAt && expiresAt < new Date()) {
            licenseError = "License expired. Please renew.";
            await supabase.rpc("update_business_info_secure", {
              p_id: businessIdResult,
              p_record: {
                license_status: "expired"
              },
              p_business_id: businessIdResult
            });
          } else {
            licenseValid = true;
          }
        } else if (status === "expired") {
          licenseError = "License expired. Please renew.";
        } else {
          licenseError = "No active license found. Please purchase a plan.";
        }
      }
      // 🔒 FIX — scrub businessInfo.id, no businessId in userData
      const safeBusinessInfo = scrubBusinessInfo(businessInfo);
      const safeUserData = stripBusinessIdFromUserData(sessionData);
      if (!licenseValid) {
        return jsonResponse({
          success: false,
          error: licenseError,
          redirect: "/pricing/",
          requiresUpgrade: true,
          sessionToken,
          userData: safeUserData,
          businessInfo: safeBusinessInfo
        }, 403);
      }
      return jsonResponse({
        success: true,
        sessionToken,
        userData: safeUserData,
        businessInfo: safeBusinessInfo,
        redirect: "/shop/"
      });
    }
    // ============================================
    // ACTION: CHECK OWNER
    // ============================================
    if (action === "check_owner") {
      const sessionToken = body.sessionToken || token;
      if (!sessionToken || typeof sessionToken !== "string") {
        return jsonResponse({
          success: false,
          error: "No token provided"
        }, 400);
      }
      const tokenHash = await sha256Hex(sessionToken);
      const { data: session, error: sessErr } = await supabase.from("user_sessions").select("user_id, revoked_at, expires_at").eq("token", tokenHash).maybeSingle();
      if (sessErr || !session) return jsonResponse({
        success: false,
        error: "Invalid session"
      }, 401);
      if (session.revoked_at) return jsonResponse({
        success: false,
        error: "Session revoked"
      }, 401);
      if (new Date(session.expires_at) < new Date()) return jsonResponse({
        success: false,
        error: "Session expired"
      }, 401);
      const { data: user, error: userErr } = await supabase.from("users").select("id, username, role, is_owner, bigmouse").eq("id", session.user_id).maybeSingle();
      if (userErr || !user) return jsonResponse({
        success: false,
        error: "User not found"
      }, 404);
      // 🔒 FIX — no businessId
      return jsonResponse({
        success: true,
        valid: true,
        userData: {
          userId: user.id,
          username: user.username,
          role: user.role,
          isOwner: user.is_owner === true,
          is_owner: user.is_owner === true,
          bigmouse: user.bigmouse === true
        }
      });
    }
    // ============================================
    // ACTION: GOOGLE LOGIN
    // ============================================
    if (action === "google_login") {
      const { credential } = body;
      if (!credential || typeof credential !== "string") {
        return jsonResponse({
          success: false,
          error: "Missing Google credential"
        }, 400);
      }
      const GOOGLE_CLIENT_ID = Deno.env.get("GOOGLE_CLIENT_ID");
      if (!GOOGLE_CLIENT_ID) {
        console.error("GOOGLE_CLIENT_ID is not set");
        return jsonResponse({
          success: false,
          error: "Server misconfigured"
        }, 500);
      }
      let gUser;
      try {
        gUser = await verifyGoogleIdToken(credential, GOOGLE_CLIENT_ID);
      } catch (err) {
        console.warn("Google token verification failed:", err.message);
        return jsonResponse({
          success: false,
          error: "Invalid Google credential"
        }, 401);
      }
      const ip = getClientIp(req);
      if (!await checkRateLimit(supabase, `google_login:ip:${ip}`, 30, 60)) {
        return jsonResponse({
          success: false,
          error: "Too many login attempts. Try again in a minute."
        }, 429);
      }
      // Pre-auth lookup — get_user_by_email_secure stays global (no p_business_id)
      const { data: existingUser } = await supabase.rpc("get_user_by_email_secure", {
        p_email: gUser.email
      });
      if (!existingUser) {
        return jsonResponse({
          success: false,
          isNewUser: true,
          redirect: "/setup/",
          userData: {
            email: gUser.email,
            full_name: gUser.name,
            username: gUser.email.split("@")[0],
            photo_url: gUser.picture,
            provider: "google"
          }
        }, 404);
      }
      if (existingUser.google_sub && existingUser.google_sub !== gUser.sub) {
        console.warn("Google sub mismatch for user", existingUser.id);
        return jsonResponse({
          success: false,
          error: "Google account mismatch"
        }, 401);
      }
      if (!existingUser.google_sub && existingUser.business_id) {
        await supabase.rpc("update_user_secure", {
          p_id: existingUser.id,
          p_record: {
            google_sub: gUser.sub
          },
          p_business_id: existingUser.business_id
        });
      }
      // ── Business lookup ──
      let businessIdResult = existingUser.business_id;
      let businessInfo = null;
      if (!businessIdResult) {
        const { data: bizInfo } = await supabase.from("business_info").select("*").limit(1).maybeSingle();
        if (bizInfo?.id) {
          businessIdResult = bizInfo.id;
          businessInfo = bizInfo;
          await supabase.rpc("update_user_secure", {
            p_id: existingUser.id,
            p_record: {
              business_id: businessIdResult,
              google_sub: gUser.sub
            },
            p_business_id: businessIdResult
          });
        }
      } else {
        // 🔒 FIX — direct select
        const { data: bizInfo, error: bizError } = await supabase.from("business_info").select("*").eq("id", businessIdResult).maybeSingle();
        if (bizError) {
          console.error("Error fetching business info:", bizError);
        } else {
          businessInfo = bizInfo;
        }
      }
      const fingerprint = deviceFingerprint || getDeviceFingerprint(req);
      const maxAllowed = Number(businessInfo?.max_devices) > 0 ? Number(businessInfo.max_devices) : 1;
      if (businessIdResult) {
        const { overLimit, currentCount } = await checkDeviceLimit(supabase, businessIdResult, fingerprint, maxAllowed);
        if (overLimit) {
          let deviceChallengeToken = null;
          try {
            deviceChallengeToken = await issueDeviceChallenge(supabase, existingUser.id, businessIdResult);
          } catch (chalErr) {
            console.error("Failed to mint device challenge:", chalErr);
          }
          return jsonResponse({
            success: false,
            error: "Device limit reached",
            deviceLimit: true,
            maxDevices: maxAllowed,
            currentDevices: currentCount,
            deviceChallengeToken,
            userData: {
              username: existingUser.username || gUser.email.split("@")[0],
              role: existingUser.role || "administrator",
              userId: existingUser.id
            }
          }, 403);
        }
        await supabase.rpc("upsert_active_device_secure", {
          p_business_id: businessIdResult,
          p_device_fingerprint: fingerprint,
          p_device_name: req.headers.get("user-agent")?.substring(0, 50) || "Unknown Device",
          p_last_active: new Date().toISOString()
        });
      }
      const sessionData = {
        userId: existingUser.id,
        username: existingUser.username || gUser.email.split("@")[0],
        role: existingUser.role || "administrator",
        email: existingUser.email,
        fullName: existingUser.full_name || gUser.name,
        isOwner: existingUser.is_owner === true || false,
        track_id: existingUser.track_id || null,
        provider: "google",
        googleId: gUser.sub,
        licensePlan: businessInfo?.license_plan || null,
        licenseStatus: businessInfo?.license_status || null,
        licenseExpires: businessInfo?.license_expires_at || null
      };
      const sessionToken = await createSession(supabase, {
        userId: existingUser.id,
        businessId: businessIdResult,
        provider: "google",
        req,
        fingerprint
      });
      let licenseValid = false;
      let licenseError = null;
      if (businessIdResult && businessInfo) {
        const hasValidStatus = businessInfo.license_status === "active" || businessInfo.license_status === "trial" || businessInfo.license_status === "trialing";
        if (businessInfo.license_plan && hasValidStatus) {
          const expiresAt = businessInfo.license_expires_at ? new Date(businessInfo.license_expires_at) : null;
          if (expiresAt && expiresAt < new Date()) {
            licenseError = "License expired. Please renew.";
          } else {
            licenseValid = true;
          }
        } else {
          licenseError = "No active license found.";
        }
      } else {
        licenseError = "No business found. Please complete setup.";
      }
      // 🔒 FIX — scrub
      const safeBusinessInfo = scrubBusinessInfo(businessInfo);
      const safeUserData = stripBusinessIdFromUserData(sessionData);
      if (!licenseValid) {
        return jsonResponse({
          success: false,
          error: licenseError,
          requiresUpgrade: true,
          redirect: "/pricing/",
          sessionToken,
          userData: safeUserData,
          businessInfo: safeBusinessInfo
        }, 403);
      }
      return jsonResponse({
        success: true,
        sessionToken,
        userData: safeUserData,
        businessInfo: safeBusinessInfo,
        redirect: "/shop/"
      });
    }
    // ============================================
    // ACTION: VERIFY USER (pre-auth — minimal fields only)
    // ============================================
    if (action === "verify_user") {
      const { userId: uid, username, role } = body;
      if (!uid) return jsonResponse({
        success: false,
        error: "Missing userId"
      }, 400);
      // 🔒 FIX — direct select, minimal columns; no business_id, no password
      const { data: user, error } = await supabase.from("users").select("id, username, role").eq("id", uid).maybeSingle();
      if (error || !user) return jsonResponse({
        success: false,
        error: "User not found"
      }, 404);
      if (username && user.username !== username) {
        return jsonResponse({
          success: false,
          error: "Username mismatch"
        }, 401);
      }
      if (role && user.role !== role) {
        return jsonResponse({
          success: false,
          error: "Role mismatch"
        }, 401);
      }
      return jsonResponse({
        success: true,
        valid: true,
        user
      });
    }
    // ============================================
    // 🔒 FIX — ACTION: VERIFY DEVICE (+ license)
    // Checks BOTH:
    //   - device limit (active_devices vs business_info.max_devices)
    //   - license validity (plan + status + expiry)
    // One round trip for /shop/ boot gating.
    // business_id is derived from sessionToken — never sent by client.
    // ============================================
    if (action === "verify_device") {
      const { sessionToken, deviceFingerprint: devFp } = body;
      if (!sessionToken || !devFp) {
        return jsonResponse({
          success: false,
          error: "Missing sessionToken or deviceFingerprint"
        }, 400);
      }
      const resolved = await resolveSession(supabase, sessionToken);
      if (resolved.error) return jsonResponse({
        success: false,
        error: resolved.error
      }, resolved.status);
      const bizId = resolved.session.business_id;
      // ── Fetch everything we need in one select ──
      const { data: biz, error: bizErr } = await supabase.from("business_info").select("max_devices, license_plan, license_status, license_expires_at").eq("id", bizId).maybeSingle();
      if (bizErr || !biz) {
        return jsonResponse({
          success: false,
          error: "Business not found"
        }, 404);
      }
      // ── License verdict (same logic as login / verify_license) ──
      const status = String(biz.license_status || "").toLowerCase();
      const hasValidStatus = status === "active" || status === "trial" || status === "trialing";
      const expiresAt = biz.license_expires_at ? new Date(biz.license_expires_at) : null;
      const now = new Date();
      const licenseValid = !!biz.license_plan && hasValidStatus && (!expiresAt || expiresAt >= now);
      let licenseError = null;
      if (!licenseValid) {
        if (status === "expired") {
          licenseError = "License expired. Please renew.";
        } else if (biz.license_plan && hasValidStatus && expiresAt && expiresAt < now) {
          licenseError = "License expired. Please renew.";
          // Auto-flip status so subsequent checks are consistent
          await supabase.rpc("update_business_info_secure", {
            p_id: bizId,
            p_record: {
              license_status: "expired"
            },
            p_business_id: bizId
          });
        } else if (biz.license_plan) {
          licenseError = "No active license found. Please purchase a plan.";
        } else {
          licenseError = "No active license found. Please purchase a plan.";
        }
      }
      // ── Device verdict ──
      const maxAllowed = Number(biz?.max_devices) > 0 ? Number(biz.max_devices) : 1;
      const requestFingerprint = devFp || getDeviceFingerprint(req);
      const { overLimit, currentCount } = await checkDeviceLimit(supabase, bizId, requestFingerprint, maxAllowed);
      // ── Combined response ──
      // authorized = true ONLY if both license AND device are OK.
      return jsonResponse({
        success: true,
        authorized: !overLimit && licenseValid,
        deviceLimit: overLimit,
        licenseValid,
        licenseError,
        maxDevices: maxAllowed,
        currentDevices: currentCount,
        licenseData: {
          plan: biz.license_plan || null,
          status: biz.license_status || null,
          expires_at: biz.license_expires_at || null,
          daysLeft: expiresAt ? Math.ceil((expiresAt.getTime() - now.getTime()) / (1000 * 60 * 60 * 24)) : null
        }
      });
    }
    // ============================================
    // 🔒 FIX — ACTION: VERIFY LICENSE
    // Was: client sent businessId
    // Now: client sends sessionToken; business_id derived from session
    // ============================================
    if (action === "verify_license") {
      const { sessionToken } = body;
      if (!sessionToken) return jsonResponse({
        success: false,
        error: "Missing sessionToken"
      }, 400);
      const resolved = await resolveSession(supabase, sessionToken);
      if (resolved.error) return jsonResponse({
        success: false,
        error: resolved.error
      }, resolved.status);
      const bizId = resolved.session.business_id;
      // 🔒 Direct select (service role, bizId is trusted)
      const { data: bizInfo, error } = await supabase.from("business_info").select("license_plan, license_status, license_expires_at").eq("id", bizId).maybeSingle();
      if (error || !bizInfo) return jsonResponse({
        success: false,
        error: "Business not found"
      }, 404);
      const status = String(bizInfo.license_status || "").toLowerCase();
      const expiresAt = bizInfo.license_expires_at ? new Date(bizInfo.license_expires_at) : null;
      const now = new Date();
      const isValid = (status === "active" || status === "trial" || status === "trialing") && (!expiresAt || expiresAt >= now);
      return jsonResponse({
        success: true,
        valid: isValid,
        licenseData: {
          plan: bizInfo.license_plan || "starter",
          status: bizInfo.license_status || "active",
          expires_at: bizInfo.license_expires_at,
          daysLeft: expiresAt ? Math.ceil((expiresAt.getTime() - now.getTime()) / (1000 * 60 * 60 * 24)) : null
        }
      });
    }
    // ============================================
    // 🔒 FIX — ACTION: GET BUSINESS
    // Was: unauthenticated, client sent businessId
    // Now: requires sessionToken; returns caller's own business only
    // ============================================
    if (action === "get_business") {
      const { sessionToken } = body;
      if (!sessionToken) return jsonResponse({
        success: false,
        error: "Missing sessionToken"
      }, 400);
      const resolved = await resolveSession(supabase, sessionToken);
      if (resolved.error) return jsonResponse({
        success: false,
        error: resolved.error
      }, resolved.status);
      const bizId = resolved.session.business_id;
      const { data: bizInfo, error } = await supabase.from("business_info").select("*").eq("id", bizId).maybeSingle();
      if (error || !bizInfo) return jsonResponse({
        success: false,
        error: "Business not found"
      }, 404);
      return jsonResponse({
        success: true,
        businessInfo: scrubBusinessInfo(bizInfo)
      });
    }
    // ============================================
    // ACTION: VERIFY SESSION
    // ============================================
    if (action === "verify") {
      const sessionToken = body.sessionToken || token;
      if (!sessionToken) return jsonResponse({
        success: false,
        error: "No token provided"
      }, 400);
      const tokenHash = await sha256Hex(sessionToken);
      const { data: session, error: sessErr } = await supabase.from("user_sessions").select("token, user_id, business_id, device_fingerprint, expires_at, revoked_at").eq("token", tokenHash).maybeSingle();
      if (sessErr || !session) return jsonResponse({
        success: false,
        error: "Invalid session"
      }, 401);
      if (session.revoked_at) return jsonResponse({
        success: false,
        error: "Session revoked"
      }, 401);
      if (new Date(session.expires_at) < new Date()) return jsonResponse({
        success: false,
        error: "Session expired"
      }, 401);
      const requestFingerprint = body.deviceFingerprint || getDeviceFingerprint(req);
      if (session.device_fingerprint && requestFingerprint && session.device_fingerprint !== requestFingerprint) {
        await supabase.from("user_sessions").update({
          revoked_at: new Date().toISOString()
        }).eq("token", tokenHash);
        console.warn(`🚨 Session used from different device. Revoked.`);
        return jsonResponse({
          success: false,
          error: "Session used from a different device"
        }, 401);
      }
      // 🔒 Direct select — no business_id needed for user payload
      const { data: user, error: userErr } = await supabase.from("users").select("id, username, role, business_id, email, full_name, photo_url, photo, first_name, surname, is_owner, permissions, track_id,bigmouse").eq("id", session.user_id).maybeSingle();
      if (userErr || !user) return jsonResponse({
        success: false,
        error: "User not found"
      }, 404);
      let businessInfo = null;
      if (session.business_id) {
        const { data: bizInfo } = await supabase.from("business_info").select("*").eq("id", session.business_id).maybeSingle();
        businessInfo = bizInfo;
      }
      if (session.business_id) {
        const maxAllowed = Number(businessInfo?.max_devices) > 0 ? Number(businessInfo.max_devices) : 1;
        // Direct membership check: is THIS device registered for this business?
        // (No "count >= max" check here — the device is either registered or not.)
        const { activeFingerprints, currentCount } = await checkDeviceLimit(supabase, session.business_id, requestFingerprint, maxAllowed);
        const isMyDeviceRegistered = requestFingerprint ? activeFingerprints.includes(requestFingerprint) : false;
        if (!isMyDeviceRegistered) {
          await supabase.from("user_sessions").update({
            revoked_at: new Date().toISOString()
          }).eq("token", tokenHash);
          console.warn(`🚪 Device not authorized on verify. Session revoked.`);
          return jsonResponse({
            success: false,
            error: "Device not authorized",
            deviceLimit: true,
            maxDevices: maxAllowed,
            currentDevices: currentCount,
            userData: {
              username: user.username,
              role: user.role,
              userId: user.id,
              bigmouse: user.bigmouse
            }
          }, 403);
        }
        await supabase.rpc("upsert_active_device_secure", {
          p_business_id: session.business_id,
          p_device_fingerprint: requestFingerprint,
          p_device_name: req.headers.get("user-agent")?.substring(0, 50) || "Unknown Device",
          p_last_active: new Date().toISOString()
        });
      }
      supabase.from("user_sessions").update({
        last_seen_at: new Date().toISOString()
      }).eq("token", tokenHash).then(()=>{});
      // 🔒 FIX — no businessId in userData; scrub businessInfo.id
      return jsonResponse({
        success: true,
        valid: true,
        userData: {
          userId: user.id,
          username: user.username,
          role: user.role,
          email: user.email,
          fullName: user.full_name,
          photo: user.photo_url || user.photo || null,
          photo_url: user.photo_url || user.photo || null,
          firstName: user.first_name || null,
          surname: user.surname || null,
          isOwner: user.is_owner === true,
          is_owner: user.is_owner === true,
          track_id: user.track_id || null,
          permissions: user.permissions || []
        },
        businessInfo: scrubBusinessInfo(businessInfo)
      });
    }
    // ============================================
    // 🔒 FIX — ACTION: FORCE LOGOUT DEVICES (Option B)
    // Was: client sent businessId + keepSessionToken + deviceChallengeToken
    // Now: client sends ONLY deviceChallengeToken
    //      business_id + user_id come from the challenge row (server-side)
    // ============================================
    if (action === "force_logout_devices") {
      const { deviceChallengeToken } = body;
      if (!deviceChallengeToken || typeof deviceChallengeToken !== "string") {
        return jsonResponse({
          success: false,
          error: "Missing deviceChallengeToken"
        }, 400);
      }
      const challengeHash = await sha256Hex(deviceChallengeToken);
      const { data: chal, error: chalErr } = await supabase.from("device_clear_challenges").select("id, business_id, user_id, expires_at, used_at").eq("challenge_hash", challengeHash).maybeSingle();
      if (chalErr || !chal) {
        return jsonResponse({
          success: false,
          error: "Invalid or expired device challenge"
        }, 401);
      }
      if (chal.used_at) {
        return jsonResponse({
          success: false,
          error: "Device challenge already used"
        }, 401);
      }
      if (new Date(chal.expires_at) < new Date()) {
        return jsonResponse({
          success: false,
          error: "Device challenge expired"
        }, 401);
      }
      const bizId = chal.business_id; // ← server-derived
      // Burn the challenge — single use
      await supabase.from("device_clear_challenges").update({
        used_at: new Date().toISOString()
      }).eq("id", chal.id);
      // Clear all active devices for this business
      const { error: devErr } = await supabase.rpc("clear_active_devices_secure", {
        p_business_id: bizId
      });
      if (devErr) {
        return jsonResponse({
          success: false,
          error: devErr.message
        }, 500);
      }
      // Revoke all sessions for this business — user must log in again
      const { error: sessErr } = await supabase.from("user_sessions").update({
        revoked_at: new Date().toISOString()
      }).eq("business_id", bizId).is("revoked_at", null);
      if (sessErr) console.error("force_logout_devices: session revoke failed", sessErr);
      await supabase.from("business_events").insert({
        business_id: bizId,
        event_type: "force_logout",
        payload: {
          reason: "device_limit_cleared",
          clearedBy: chal.user_id,
          at: new Date().toISOString()
        }
      });
      await auditLog(supabase, {
        businessId: bizId,
        eventType: "auth.all_devices_cleared",
        payload: {
          cleared_by: chal.user_id,
          ip: getClientIp(req)
        }
      });
      return jsonResponse({
        success: true,
        message: "All devices cleared. Please sign in again."
      });
    }
    // ============================================
    // ACTION: FIND USER (Password Reset)
    // ============================================
    if (action === "find_user") {
      const searchValue = (body.username || body.email || "").trim();
      if (!searchValue) {
        return jsonResponse({
          success: false,
          error: "Username or email is required"
        }, 400);
      }
      const ip = getClientIp(req);
      if (!await checkRateLimit(supabase, `find_user:ip:${ip}`, 10, 60)) {
        return jsonResponse({
          success: false,
          error: "Too many requests. Try again in a minute."
        }, 429);
      }
      const { data: user, error } = await supabase.from("users").select("id, username, email, security_questions, business_id").or(`username.ilike.${searchValue},email.eq.${searchValue}`).maybeSingle();
      if (error || !user) return jsonResponse({
        success: false,
        error: "No account found"
      }, 404);
      const resetSessionToken = randomToken(32);
      const resetSessionHash = await sha256Hex(resetSessionToken);
      await supabase.from("password_reset_tokens").insert({
        user_id: user.id,
        token_hash: resetSessionHash,
        method: "find_user_init",
        expires_at: new Date(Date.now() + 15 * 60 * 1000).toISOString()
      });
      const rawQuestions = Array.isArray(user.security_questions) ? user.security_questions : [];
      const safeQuestions = rawQuestions.map((q, i)=>({
          index: i,
          question: q?.question || ""
        }));
      return jsonResponse({
        success: true,
        resetSessionToken,
        user: {
          username: user.username,
          has_email: !!user.email,
          has_security_questions: safeQuestions.length >= 2,
          security_questions: safeQuestions
        }
      });
    }
    if (action === "logout") {
      const sessionToken = body.sessionToken || token;
      if (!sessionToken || typeof sessionToken !== "string") {
        return jsonResponse({
          success: false,
          error: "Missing sessionToken"
        }, 400);
      }
      const tokenHash = await sha256Hex(sessionToken);
      const { data: session, error: sessErr } = await supabase.from("user_sessions").select("user_id, business_id, revoked_at").eq("token", tokenHash).maybeSingle();
      if (sessErr || !session) {
        return jsonResponse({
          success: false,
          error: "Invalid session"
        }, 401);
      }
      if (session.revoked_at) {
        // Idempotent — already revoked. Treat as success.
        return jsonResponse({
          success: true,
          alreadyRevoked: true
        });
      }
      await supabase.from("user_sessions").update({
        revoked_at: new Date().toISOString()
      }).eq("token", tokenHash);
      await auditLog(supabase, {
        businessId: session.business_id,
        eventType: "auth.logout",
        payload: {
          user_id: session.user_id,
          ip: getClientIp(req)
        }
      });
      return jsonResponse({
        success: true
      });
    }
    // ============================================
    // ACTION: VERIFY PASSWORD (Step-Up Auth)
    // ============================================
    if (action === "verify_password") {
      const { username, password, sessionToken } = body;
      if (!username || !password || !sessionToken) {
        return jsonResponse({
          success: false,
          error: "Missing fields"
        }, 400);
      }
      const resolved = await resolveSession(supabase, sessionToken);
      if (resolved.error) return jsonResponse({
        success: false,
        error: resolved.error
      }, resolved.status);
      // 🔒 Scope to the session's business (username is unique per business)
      const { data: user } = await supabase.from("users").select("id, username, password").eq("username", username).eq("business_id", resolved.session.business_id).maybeSingle();
      if (!user || !user.password) return jsonResponse({
        success: false,
        error: "User not found"
      }, 404);
      let isPasswordCorrect = false;
      if (user.password.startsWith("$2a$") || user.password.startsWith("$2b$")) {
        isPasswordCorrect = await bcrypt.compare(password, user.password);
      }
      if (!isPasswordCorrect) return jsonResponse({
        success: false,
        error: "Incorrect password"
      }, 401);
      return jsonResponse({
        success: true,
        verified: true
      });
    }
    // ============================================
    // ACTION: VERIFY SECURITY ANSWERS
    // ============================================
    if (action === "verify_security_answers") {
      const { resetSessionToken, answers } = body;
      if (!resetSessionToken || !Array.isArray(answers) || answers.length < 2) {
        return jsonResponse({
          success: false,
          error: "Missing token or answers"
        }, 400);
      }
      const ip = getClientIp(req);
      if (!await checkRateLimit(supabase, `sec_answers:ip:${ip}`, 20, 60)) {
        return jsonResponse({
          success: false,
          error: "Too many attempts. Try again in a minute."
        }, 429);
      }
      const tokenHash = await sha256Hex(resetSessionToken);
      const { data: tokenRow, error: tokenErr } = await supabase.from("password_reset_tokens").select("user_id, expires_at, used_at").eq("token_hash", tokenHash).eq("method", "find_user_init").maybeSingle();
      if (tokenErr || !tokenRow || tokenRow.used_at || new Date(tokenRow.expires_at) < new Date()) {
        return jsonResponse({
          success: false,
          error: "Invalid or expired session. Please restart."
        }, 401);
      }
      const uid = tokenRow.user_id;
      const { data: rl } = await supabase.from("password_reset_attempts").select("failed_attempts, locked_until").eq("user_id", uid).maybeSingle();
      if (rl?.locked_until && new Date(rl.locked_until) > new Date()) {
        return jsonResponse({
          success: false,
          error: "Too many attempts. Try again later."
        }, 429);
      }
      const { data: user, error } = await supabase.from("users").select("security_questions").eq("id", uid).maybeSingle();
      if (error || !user) return jsonResponse({
        success: false,
        error: "User not found"
      }, 404);
      const stored = Array.isArray(user.security_questions) ? user.security_questions : [];
      if (stored.length < 2) return jsonResponse({
        success: false,
        error: "Security questions not set up"
      }, 400);
      const norm = (s)=>String(s ?? "").trim().toLowerCase();
      const a1Match = await bcrypt.compare(norm(answers[0]), stored[0]?.answer || "");
      const a2Match = await bcrypt.compare(norm(answers[1]), stored[1]?.answer || "");
      const ok = a1Match && a2Match;
      if (!ok) {
        const newAttempts = (rl?.failed_attempts || 0) + 1;
        const lockUntil = newAttempts >= 5 ? new Date(Date.now() + 15 * 60 * 1000).toISOString() : null;
        await supabase.from("password_reset_attempts").upsert({
          user_id: uid,
          failed_attempts: newAttempts,
          locked_until: lockUntil
        });
        return jsonResponse({
          success: true,
          verified: false
        });
      }
      await supabase.from("password_reset_tokens").update({
        used_at: new Date().toISOString()
      }).eq("token_hash", tokenHash);
      await supabase.from("password_reset_attempts").upsert({
        user_id: uid,
        failed_attempts: 0,
        locked_until: null
      });
      const finalResetToken = await issueResetToken(supabase, uid, "security_answers");
      return jsonResponse({
        success: true,
        verified: true,
        resetToken: finalResetToken
      });
    }
    // ============================================
    // ACTION: SAVE SECURITY QUESTIONS
    // ============================================
    if (action === "save_security_questions") {
      const { sessionToken, questions } = body;
      if (!sessionToken || !Array.isArray(questions) || questions.length !== 2) {
        return jsonResponse({
          success: false,
          error: "Missing session token or invalid questions"
        }, 400);
      }
      const resolved = await resolveSession(supabase, sessionToken);
      if (resolved.error) return jsonResponse({
        success: false,
        error: resolved.error
      }, resolved.status);
      const salt = await bcrypt.genSalt(12);
      const hashedQuestions = await Promise.all(questions.map(async (q)=>({
          question: q.question,
          answer: await bcrypt.hash(String(q.answer ?? "").trim().toLowerCase(), salt)
        })));
      const { error } = await supabase.rpc("update_user_secure", {
        p_id: resolved.session.user_id,
        p_record: {
          security_questions: hashedQuestions
        },
        p_business_id: resolved.session.business_id
      });
      if (error) return jsonResponse({
        success: false,
        error: error.message
      }, 500);
      return jsonResponse({
        success: true,
        message: "Security questions saved securely"
      });
    }
    // ============================================
    // ACTION: SEND VERIFICATION CODE
    // ============================================
    if (action === "send_verification_code") {
      const { email: userEmail } = body;
      if (!userEmail || typeof userEmail !== "string") {
        return jsonResponse({
          success: false,
          error: "Email is required"
        }, 400);
      }
      const ip = getClientIp(req);
      if (!await checkRateLimit(supabase, `send_code:ip:${ip}`, 20, 3600)) {
        return jsonResponse({
          success: false,
          error: "Too many code requests from this network. Try again later."
        }, 429);
      }
      try {
        const url = `${Deno.env.get("SUPABASE_URL")}/functions/v1/send-verification-code`;
        const response = await fetch(url, {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "Authorization": `Bearer ${Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""}`
          },
          body: JSON.stringify({
            email: userEmail,
            purpose: "password_reset"
          })
        });
        const result = await response.json().catch(()=>({}));
        return jsonResponse({
          success: response.ok,
          message: result.success ? "Verification code sent" : result.error || result.message || "Could not send code",
          code: result.code
        }, response.status);
      } catch (err) {
        console.error("send_verification_code proxy error:", err);
        return jsonResponse({
          success: false,
          error: "Email service unavailable"
        }, 502);
      }
    }
    // ============================================
    // ACTION: VERIFY CODE
    // ============================================
    if (action === "verify_code") {
      const { email: userEmail, code: userCode } = body;
      if (!userEmail || !userCode) {
        return jsonResponse({
          success: false,
          error: "Email and code are required"
        }, 400);
      }
      const ip = getClientIp(req);
      if (!await checkRateLimit(supabase, `verify_code:ip:${ip}`, 30, 60)) {
        return jsonResponse({
          success: false,
          error: "Too many attempts. Try again in a minute."
        }, 429);
      }
      try {
        const url = `${Deno.env.get("SUPABASE_URL")}/functions/v1/verify-email-code`;
        const response = await fetch(url, {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "Authorization": `Bearer ${Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""}`
          },
          body: JSON.stringify({
            email: userEmail,
            code: userCode,
            purpose: "password_reset"
          })
        });
        const result = await response.json().catch(()=>({}));
        return jsonResponse({
          success: response.ok,
          verified: result.verified === true,
          resetToken: result.verificationToken || null,
          error: result.error
        }, response.status);
      } catch (err) {
        console.error("verify_code proxy error:", err);
        return jsonResponse({
          success: false,
          error: "Verification service unavailable"
        }, 502);
      }
    }
    // ============================================
    // ACTION: REVOKE ONE DEVICE
    // ============================================
    if (action === "revoke_device") {
      const { sessionToken, deviceFingerprint } = body;
      if (!sessionToken || !deviceFingerprint) {
        return jsonResponse({
          success: false,
          error: "Missing sessionToken or deviceFingerprint"
        }, 400);
      }
      const resolved = await resolveSession(supabase, sessionToken);
      if (resolved.error) return jsonResponse({
        success: false,
        error: resolved.error
      }, resolved.status);
      const session = resolved.session;
      const callerFingerprint = body.callerFingerprint || null;
      if (callerFingerprint && callerFingerprint === deviceFingerprint) {
        return jsonResponse({
          success: false,
          error: "You cannot revoke your own device"
        }, 400);
      }
      const { error: sessErr } = await supabase.from("user_sessions").update({
        revoked_at: new Date().toISOString()
      }).eq("business_id", session.business_id).eq("device_fingerprint", deviceFingerprint).is("revoked_at", null);
      if (sessErr) console.error("revoke_device: session revoke failed", sessErr);
      const { error: devErr } = await supabase.from("active_devices").delete().eq("business_id", session.business_id).eq("device_fingerprint", deviceFingerprint);
      if (devErr) {
        console.error("revoke_device: device delete failed", devErr);
        return jsonResponse({
          success: false,
          error: devErr.message
        }, 500);
      }
      await supabase.from("business_events").insert({
        business_id: session.business_id,
        event_type: "force_logout",
        payload: {
          targetFingerprint: deviceFingerprint,
          reason: "device_revoked",
          at: new Date().toISOString()
        }
      });
      await auditLog(supabase, {
        businessId: session.business_id,
        eventType: "auth.device_revoked",
        payload: {
          revoked_by_user: session.user_id,
          target_fingerprint: deviceFingerprint
        }
      });
      return jsonResponse({
        success: true,
        message: "Device revoked"
      });
    }
    // ============================================
    // ACTION: REVOKE OTHER DEVICES
    // ============================================
    if (action === "revoke_other_devices") {
      const { sessionToken } = body;
      if (!sessionToken || typeof sessionToken !== "string") {
        return jsonResponse({
          success: false,
          error: "Missing sessionToken"
        }, 400);
      }
      const tokenHash = await sha256Hex(sessionToken);
      const { data: callerSession, error: callerErr } = await supabase.from("user_sessions").select("token, user_id, business_id, device_fingerprint, revoked_at, expires_at").eq("token", tokenHash).maybeSingle();
      if (callerErr) {
        console.error("revoke_other_devices: caller lookup failed", callerErr);
        return jsonResponse({
          success: false,
          error: "Session lookup failed"
        }, 500);
      }
      if (!callerSession || callerSession.revoked_at || new Date(callerSession.expires_at) < new Date()) {
        return jsonResponse({
          success: false,
          error: "Invalid session"
        }, 401);
      }
      const { data: revoked, error: sessErr } = await supabase.from("user_sessions").update({
        revoked_at: new Date().toISOString()
      }).eq("user_id", callerSession.user_id).eq("business_id", callerSession.business_id).neq("token", tokenHash).is("revoked_at", null).select("token, device_fingerprint");
      if (sessErr) {
        console.error("revoke_other_devices: session revoke failed", sessErr);
        return jsonResponse({
          success: false,
          error: sessErr.message
        }, 500);
      }
      const revokedFingerprints = [
        ...new Set((revoked || []).map((r)=>r.device_fingerprint).filter((fp)=>fp && fp !== callerSession.device_fingerprint))
      ];
      if (revokedFingerprints.length > 0) {
        const { error: devErr } = await supabase.from("active_devices").delete().eq("business_id", callerSession.business_id).in("device_fingerprint", revokedFingerprints);
        if (devErr) console.error("revoke_other_devices: device cleanup failed", devErr);
      }
      await supabase.from("business_events").insert({
        business_id: callerSession.business_id,
        event_type: "force_logout",
        payload: {
          reason: "revoke_other_devices",
          target_user_id: callerSession.user_id,
          kept_device_fingerprint: callerSession.device_fingerprint,
          revoked_count: (revoked || []).length,
          at: new Date().toISOString()
        }
      });
      await auditLog(supabase, {
        businessId: callerSession.business_id,
        eventType: "auth.other_devices_revoked",
        payload: {
          user_id: callerSession.user_id,
          revoked_count: (revoked || []).length,
          revoked_fingerprints: revokedFingerprints,
          ip: getClientIp(req)
        }
      });
      return jsonResponse({
        success: true,
        revoked_count: (revoked || []).length,
        kept_device_fingerprint: callerSession.device_fingerprint,
        message: `Logged out ${(revoked || []).length} other device(s).`
      });
    }
    // ============================================
    // ACTION: RESET PASSWORD
    // ============================================
    if (action === "reset_password") {
      const { newPassword: newPwd, resetToken } = body;
      const ip = getClientIp(req);
      if (!await checkRateLimit(supabase, `reset_pwd:ip:${ip}`, 10, 3600)) {
        return jsonResponse({
          success: false,
          error: "Too many reset attempts. Try again later."
        }, 429);
      }
      if (!newPwd || !resetToken) {
        return jsonResponse({
          success: false,
          error: "New password and reset token are required"
        }, 400);
      }
      if (newPwd.length < 8) {
        return jsonResponse({
          success: false,
          error: "Password must be at least 8 characters"
        }, 400);
      }
      const tokenHash = await sha256Hex(resetToken);
      const { data: tokenRow, error: tokenErr } = await supabase.from("password_reset_tokens").select("id, user_id, expires_at, used_at").eq("token_hash", tokenHash).maybeSingle();
      if (tokenErr || !tokenRow || tokenRow.used_at || new Date(tokenRow.expires_at) < new Date()) {
        return jsonResponse({
          success: false,
          error: "Invalid or expired reset token"
        }, 401);
      }
      const uid = tokenRow.user_id;
      await supabase.from("password_reset_tokens").update({
        used_at: new Date().toISOString()
      }).eq("id", tokenRow.id);
      const salt = await bcrypt.genSalt(12);
      const hashedPassword = await bcrypt.hash(newPwd, salt);
      // 🔒 FIX — direct select (service role, internal read) instead of get_user_by_id_secure
      const { data: userData, error: fetchErr } = await supabase.from("users").select("business_id").eq("id", uid).maybeSingle();
      if (fetchErr || !userData?.business_id) {
        return jsonResponse({
          success: false,
          error: "User has no business_id"
        }, 400);
      }
      const bizId = userData.business_id;
      const { error } = await supabase.rpc("update_user_secure", {
        p_id: uid,
        p_record: {
          password: hashedPassword
        },
        p_business_id: bizId
      });
      if (error) return jsonResponse({
        success: false,
        error: error.message
      }, 500);
      await supabase.from("user_sessions").update({
        revoked_at: new Date().toISOString()
      }).eq("user_id", uid).is("revoked_at", null);
      await supabase.from("business_events").insert({
        business_id: bizId,
        event_type: "force_logout",
        payload: {
          reason: "password_reset",
          user_id: uid
        }
      });
      return jsonResponse({
        success: true,
        message: "Password reset successfully"
      });
    }
    // Unknown action
    return jsonResponse({
      success: false,
      error: `Unknown action: ${action}`
    }, 400);
  } catch (error) {
    console.error("❌ Edge Function Error:", error.message);
    return jsonResponse({
      success: false,
      error: error.message || "Internal server error"
    }, 500);
  }
});
