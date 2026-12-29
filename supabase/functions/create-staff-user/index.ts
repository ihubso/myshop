import { createClient } from 'jsr:@supabase/supabase-js@2';
import bcrypt from 'npm:bcryptjs@2.4.3';
// ─────────────────────────────────────────────────────────────
// CONFIGURATION
// ─────────────────────────────────────────────────────────────
const allowedOrigins = [
  'https://invent.suctech.store',
  'https://stocksalesapp.store',
  'https://www.stocksalesapp.store',
  'http://127.0.0.1:5500',
  'http://localhost:5500'
];
const corsHeaders = {
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Vary': 'Origin'
};
function jsonResponse(body, status, origin) {
  const headers = new Headers(corsHeaders);
  headers.set('Access-Control-Allow-Origin', origin && allowedOrigins.includes(origin) ? origin : '*');
  headers.set('Content-Type', 'application/json');
  return new Response(JSON.stringify(body), {
    status,
    headers
  });
}
// ─────────────────────────────────────────────────────────────
// SHA-256
// Must match the hashing method used by db-rpc.
// ─────────────────────────────────────────────────────────────
async function sha256Hex(input) {
  const buf = new TextEncoder().encode(input);
  const digest = await crypto.subtle.digest('SHA-256', buf);
  return Array.from(new Uint8Array(digest)).map((b)=>b.toString(16).padStart(2, '0')).join('');
}
// ─────────────────────────────────────────────────────────────
// ONE-TIME EMAIL VERIFICATION
// Atomically consumes the verification token.
// ─────────────────────────────────────────────────────────────
async function consumeVerificationToken(supabaseAdmin, email, rawToken, purpose) {
  if (!rawToken || !email) return false;
  const tokenHash = await sha256Hex(rawToken);
  const { data, error } = await supabaseAdmin.from('verified_emails').select('id, expires_at').eq('email', email.toLowerCase()).eq('purpose', purpose).eq('token_hash', tokenHash).is('consumed_at', null).maybeSingle();
  if (error) {
    console.error('Email verification lookup failed:', error.message);
    return false;
  }
  if (!data) return false;
  if (!data.expires_at || new Date(data.expires_at).getTime() <= Date.now()) {
    return false;
  }
  // Only one request can successfully consume this token.
  const { data: consumed, error: burnError } = await supabaseAdmin.from('verified_emails').update({
    consumed_at: new Date().toISOString()
  }).eq('id', data.id).is('consumed_at', null).gt('expires_at', new Date().toISOString()).select('id').maybeSingle();
  if (burnError) {
    console.error('Email verification consumption failed:', burnError.message);
    return false;
  }
  return !!consumed;
}
// ─────────────────────────────────────────────────────────────
// MAIN EDGE FUNCTION
// ─────────────────────────────────────────────────────────────
Deno.serve(async (req)=>{
  const reqOrigin = req.headers.get('origin') || '';
  // CORS preflight
  if (req.method === 'OPTIONS') {
    if (reqOrigin && !allowedOrigins.includes(reqOrigin)) {
      return jsonResponse({
        error: 'Unauthorized origin'
      }, 403, reqOrigin);
    }
    return new Response('ok', {
      status: 200,
      headers: {
        ...corsHeaders,
        'Access-Control-Allow-Origin': reqOrigin && allowedOrigins.includes(reqOrigin) ? reqOrigin : '*'
      }
    });
  }
  if (req.method !== 'POST') {
    return jsonResponse({
      error: 'Method not allowed'
    }, 405, reqOrigin);
  }
  // Reject unknown browser origins.
  if (reqOrigin && !allowedOrigins.includes(reqOrigin)) {
    return jsonResponse({
      error: 'Unauthorized origin'
    }, 403, reqOrigin);
  }
  try {
    // ─────────────────────────────────────────────────────────
    // 1. READ REQUEST
    // ─────────────────────────────────────────────────────────
    const body = await req.json().catch(()=>null);
    if (!body || typeof body !== 'object' || Array.isArray(body)) {
      return jsonResponse({
        error: 'Invalid request body'
      }, 400, reqOrigin);
    }
    const { username, password, full_name, first_name, surname, role, email, phone, address, photo_url, verificationToken, sessionToken } = body;
    // businessId, created_by and created_by_name from the client
    // are deliberately NOT trusted or used.
    const cleanUsername = typeof username === 'string' ? username.trim() : '';
    const cleanEmail = typeof email === 'string' ? email.trim().toLowerCase() : '';
    if (!cleanUsername || typeof password !== 'string' || !password) {
      return jsonResponse({
        error: 'Username and password are required'
      }, 400, reqOrigin);
    }
    if (cleanUsername.length > 100 || password.length > 1024) {
      return jsonResponse({
        error: 'Username or password exceeds the allowed length'
      }, 400, reqOrigin);
    }
    if (!cleanEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(cleanEmail)) {
      return jsonResponse({
        error: 'A valid email address is required'
      }, 400, reqOrigin);
    }
    if (typeof verificationToken !== 'string' || !verificationToken) {
      return jsonResponse({
        error: 'Email verification is required'
      }, 403, reqOrigin);
    }
    // A valid session is mandatory.
    if (typeof sessionToken !== 'string' || sessionToken.length < 20 || sessionToken.length > 4096) {
      return jsonResponse({
        error: 'Authentication required'
      }, 401, reqOrigin);
    }
    // Only supported roles are accepted.
    const requestedRole = role === 'administrator' ? 'administrator' : 'sales';
    // ─────────────────────────────────────────────────────────
    // 2. INITIALIZE SUPABASE ADMIN CLIENT
    // ─────────────────────────────────────────────────────────
    const supabaseUrl = Deno.env.get('SUPABASE_URL');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!supabaseUrl || !serviceRoleKey) {
      console.error('Required Supabase environment variables are missing');
      return jsonResponse({
        error: 'Server configuration error'
      }, 500, reqOrigin);
    }
    const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
      auth: {
        persistSession: false,
        autoRefreshToken: false
      }
    });
    // ─────────────────────────────────────────────────────────
    // 3. VALIDATE SESSION TOKEN
    // ─────────────────────────────────────────────────────────
    const sessionHash = await sha256Hex(sessionToken);
    const { data: session, error: sessionError } = await supabaseAdmin.from('user_sessions').select('user_id, business_id, revoked_at, expires_at').eq('token', sessionHash).maybeSingle();
    if (sessionError || !session) {
      return jsonResponse({
        error: 'Invalid session'
      }, 401, reqOrigin);
    }
    if (session.revoked_at || !session.expires_at || new Date(session.expires_at).getTime() <= Date.now()) {
      return jsonResponse({
        error: 'Session revoked or expired'
      }, 401, reqOrigin);
    }
    // IMPORTANT:
    // Business identity comes ONLY from the validated session.
    const trustedBusinessId = session.business_id;
    const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
    if (typeof trustedBusinessId !== 'string' || !uuidPattern.test(trustedBusinessId)) {
      return jsonResponse({
        error: 'Invalid business associated with session'
      }, 403, reqOrigin);
    }
    // ─────────────────────────────────────────────────────────
    // 4. VERIFY BUSINESS EXISTS
    // ─────────────────────────────────────────────────────────
    const { data: business, error: businessError } = await supabaseAdmin.from('business_info').select('id').eq('id', trustedBusinessId).maybeSingle();
    if (businessError || !business) {
      console.error('Business verification failed:', businessError?.message);
      return jsonResponse({
        error: 'Business not found or not authorized'
      }, 403, reqOrigin);
    }
    // ─────────────────────────────────────────────────────────
    // 5. LOAD CALLER FROM VALIDATED SESSION
    // ─────────────────────────────────────────────────────────
    const { data: caller, error: callerError } = await supabaseAdmin.from('users').select('id, username, role, business_id, is_owner, full_name').eq('id', session.user_id).maybeSingle();
    if (callerError || !caller) {
      return jsonResponse({
        error: 'Caller not found'
      }, 401, reqOrigin);
    }
    // Caller must belong to the session's business.
    if (caller.business_id !== trustedBusinessId) {
      return jsonResponse({
        error: 'Caller does not belong to this business'
      }, 403, reqOrigin);
    }
    // ─────────────────────────────────────────────────────────
    // 6. AUTHORIZATION
    // ─────────────────────────────────────────────────────────
    const isOwner = caller.is_owner === true;
    if (requestedRole === 'administrator') {
      // Only the system owner can create administrators.
      if (!isOwner) {
        return jsonResponse({
          error: 'Only the system owner can create administrators'
        }, 403, reqOrigin);
      }
    } else {
      // Administrators and owners can create sales staff.
      if (caller.role !== 'administrator' && !isOwner) {
        return jsonResponse({
          error: 'Only administrators can create staff users'
        }, 403, reqOrigin);
      }
    }
    // ─────────────────────────────────────────────────────────
    // 7. CHECK DUPLICATE USERNAME
    // ─────────────────────────────────────────────────────────
    const { data: existingUsername, error: usernameError } = await supabaseAdmin.from('users').select('id').eq('username', cleanUsername).limit(1).maybeSingle();
    if (usernameError) {
      console.error('Username check failed:', usernameError.message);
      return jsonResponse({
        error: 'Could not verify username availability'
      }, 500, reqOrigin);
    }
    if (existingUsername) {
      return jsonResponse({
        error: 'Username already exists'
      }, 409, reqOrigin);
    }
    // ─────────────────────────────────────────────────────────
    // 8. CHECK DUPLICATE EMAIL
    // ─────────────────────────────────────────────────────────
    const { data: existingEmail, error: emailCheckError } = await supabaseAdmin.from('users').select('id').eq('email', cleanEmail).limit(1).maybeSingle();
    if (emailCheckError) {
      console.error('Email check failed:', emailCheckError.message);
      return jsonResponse({
        error: 'Could not verify email availability'
      }, 500, reqOrigin);
    }
    if (existingEmail) {
      return jsonResponse({
        error: 'This email address is already registered'
      }, 409, reqOrigin);
    }
    // ─────────────────────────────────────────────────────────
    // 9. VERIFY AND CONSUME EMAIL OWNERSHIP TOKEN
    // ─────────────────────────────────────────────────────────
    const purpose = requestedRole === 'administrator' ? 'admin_create' : 'sales_create';
    const tokenOk = await consumeVerificationToken(supabaseAdmin, cleanEmail, verificationToken, purpose);
    if (!tokenOk) {
      return jsonResponse({
        error: 'Email verification required, invalid or expired'
      }, 403, reqOrigin);
    }
    // ─────────────────────────────────────────────────────────
    // 10. HASH PASSWORD
    // ─────────────────────────────────────────────────────────
    const hashedPassword = await bcrypt.hash(password, 10);
    // ─────────────────────────────────────────────────────────
    // 11. CREATE USER
    // ─────────────────────────────────────────────────────────
    const insertPayload = {
      username: cleanUsername,
      password: hashedPassword,
      full_name: typeof full_name === 'string' && full_name.trim() ? full_name.trim() : cleanUsername,
      first_name: typeof first_name === 'string' ? first_name.trim() : '',
      surname: typeof surname === 'string' ? surname.trim() : '',
      role: requestedRole,
      email: cleanEmail,
      phone: typeof phone === 'string' ? phone.trim() : '',
      address: typeof address === 'string' ? address.trim() : '',
      photo_url: typeof photo_url === 'string' && photo_url.trim() ? photo_url.trim() : null,
      // Trusted UUID from the validated session.
      business_id: trustedBusinessId,
      is_owner: false,
      isOwner: false,
      // Both fields are derived from the authenticated caller.
      created_by: caller.id,
      created_by_name: caller.full_name || caller.username || null,
      created_at: new Date().toISOString()
    };
    const { data: newUser, error: insertError } = await supabaseAdmin.from('users').insert(insertPayload).select('id, username, full_name, first_name, surname, role, email, phone, address, photo_url, business_id, is_owner, created_by, created_by_name, created_at, track_id').single();
    if (insertError) {
      console.error('User insert failed:', insertError.message);
      return jsonResponse({
        error: 'Unable to create user. Please try again.'
      }, 500, reqOrigin);
    }
    // ─────────────────────────────────────────────────────────
    // 12. SUCCESS
    // ─────────────────────────────────────────────────────────
    console.log('Staff account created successfully:', {
      userId: newUser.id,
      businessId: trustedBusinessId,
      role: requestedRole,
      trackId: newUser.track_id
    });
    return jsonResponse({
      success: true,
      message: 'User created successfully',
      user: newUser
    }, 201, reqOrigin);
  } catch (error) {
    // Never log request bodies, passwords, or session tokens.
    console.error('Create Staff Edge Function error:', error instanceof Error ? error.message : 'Unknown error');
    return jsonResponse({
      error: 'Internal server error while creating user'
    }, 500, reqOrigin);
  }
});
