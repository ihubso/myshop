import { createClient } from 'jsr:@supabase/supabase-js@2';
const ALLOWED_ORIGINS = new Set([
  "https://invent.suctech.store",
  "http://localhost:5500",
  "http://127.0.0.1:5500"
]);
function corsFor(req) {
  const origin = req.headers.get("Origin") ?? "";
  if (!origin) return {};
  if (!ALLOWED_ORIGINS.has(origin)) return null;
  return {
    "Access-Control-Allow-Origin": origin,
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type, Authorization",
    "Vary": "Origin"
  };
}
async function sha256Hex(input) {
  const buf = new TextEncoder().encode(input);
  const digest = await crypto.subtle.digest('SHA-256', buf);
  return Array.from(new Uint8Array(digest)).map((b)=>b.toString(16).padStart(2, '0')).join('');
}
Deno.serve(async (req)=>{
  const cors = corsFor(req);
  if (cors === null) return new Response(JSON.stringify({
    error: "Origin not allowed"
  }), {
    status: 403
  });
  if (req.method === 'OPTIONS') return new Response('ok', {
    headers: cors
  });
  const json = (body, status = 200)=>new Response(JSON.stringify(body), {
      status,
      headers: {
        ...cors,
        'Content-Type': 'application/json'
      }
    });
  try {
    const { reference, sessionToken } = await req.json();
    if (!reference || !sessionToken) {
      return json({
        error: 'Reference and sessionToken required'
      }, 400);
    }
    const supabase = createClient(Deno.env.get('SUPABASE_URL') ?? '', Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '', {
      auth: {
        persistSession: false
      }
    });
    // 1. Verify session
    const tokenHash = await sha256Hex(sessionToken);
    const { data: session, error: sessionErr } = await supabase.from('user_sessions').select('user_id, business_id, revoked_at, expires_at').eq('token', tokenHash).maybeSingle();
    if (sessionErr || !session) return json({
      error: 'Invalid session'
    }, 401);
    if (session.revoked_at) return json({
      error: 'Session revoked'
    }, 401);
    if (new Date(session.expires_at) < new Date()) return json({
      error: 'Session expired'
    }, 401);
    // 2. Look up the payment_intent by reference
    const { data: intent, error: intentErr } = await supabase.from('payment_intents').select('id, business_id, user_id, plan, interval, amount, status').eq('reference', reference).maybeSingle();
    if (intentErr || !intent) {
      return json({
        error: 'Payment intent not found'
      }, 404);
    }
    // 🔒 Intent must belong to the session's business
    if (intent.business_id !== session.business_id) {
      return json({
        error: 'Payment intent does not match session business'
      }, 403);
    }
    // 🔒 Idempotent — already completed
    if (intent.status === 'completed') {
      return json({
        success: true,
        plan: intent.plan,
        alreadyActivated: true
      });
    }
    // 3. Verify with Gumroad API
    // Gumroad's API: GET https://api.gumroad.com/v2/sales/{sale_id}
    // We don't have the sale_id here — the reference IS the intent reference.
    // The webhook is the primary activation path; this is the "user clicked
    // back, let's check if the webhook fired" path.
    //
    // Strategy: check if the webhook already activated (intent.status = completed),
    // or if the business_info already shows the license.
    // If neither — return "still pending" — frontend polls.
    const { data: biz } = await supabase.from('business_info').select('license_status, license_plan, license_expires_at').eq('id', session.business_id).maybeSingle();
    if (biz && biz.license_status === 'active' && biz.license_plan === intent.plan) {
      // Webhook already activated the license — mark the intent completed
      await supabase.from('payment_intents').update({
        status: 'completed',
        completed_at: new Date().toISOString()
      }).eq('id', intent.id);
      return json({
        success: true,
        plan: intent.plan,
        alreadyActivated: true,
        expires_at: biz.license_expires_at
      });
    }
    // Webhook hasn't fired yet — return pending
    return json({
      success: false,
      pending: true,
      error: 'Payment still processing. Please wait...'
    }, 202);
  } catch (err) {
    console.error('verify-gumroad crash:', err);
    return json({
      error: 'Internal server error'
    }, 500);
  }
});
