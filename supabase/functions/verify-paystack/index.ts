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
    // 1. Verify Session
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
    // 2. Look up the payment_intent by reference — this is the trusted source
    //    of (business_id, user_id, plan, interval)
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
    // 🔒 Idempotent — if already completed, return success
    if (intent.status === 'completed') {
      return json({
        success: true,
        plan: intent.plan,
        alreadyActivated: true
      });
    }
    // 3. Verify with Paystack API
    const paystackSecret = Deno.env.get('PAYSTACK_SECRET_KEY');
    if (!paystackSecret) return json({
      error: 'Paystack not configured'
    }, 500);
    const paystackRes = await fetch(`https://api.paystack.co/transaction/verify/${reference}`, {
      method: 'GET',
      headers: {
        'Authorization': `Bearer ${paystackSecret}`,
        'Content-Type': 'application/json'
      }
    });
    const paystackData = await paystackRes.json();
    if (!paystackRes.ok || !paystackData.status || paystackData.data.status !== 'success') {
      return json({
        error: 'Payment verification failed or not successful'
      }, 400);
    }
    // 🔒 Amount match — the verified amount must match the intent amount (in kobo)
    const verifiedAmount = Number(paystackData.data.amount || 0);
    const expectedAmount = Math.round(Number(intent.amount) * 100); // convert to kobo
    if (verifiedAmount !== expectedAmount) {
      return json({
        error: 'Amount mismatch',
        expected: expectedAmount,
        got: verifiedAmount
      }, 400);
    }
    // 4. Calculate Expiry
    const expiresAt = new Date();
    if (intent.interval === 'yearly') {
      expiresAt.setFullYear(expiresAt.getFullYear() + 1);
    } else {
      expiresAt.setMonth(expiresAt.getMonth() + 1);
    }
    // 5. Activate License in Database
    const { error: updateErr } = await supabase.from('business_info').update({
      license_status: 'active',
      license_plan: intent.plan,
      license_expires_at: expiresAt.toISOString(),
      license_activated_at: new Date().toISOString()
    }).eq('id', session.business_id);
    if (updateErr) throw updateErr;
    // 6. Mark the payment_intent as completed
    await supabase.from('payment_intents').update({
      status: 'completed',
      completed_at: new Date().toISOString()
    }).eq('id', intent.id);
    // 7. Save transaction record (for audit)
    await supabase.from('transactions').insert({
      user_id: session.user_id,
      business_id: session.business_id,
      reference: reference,
      plan: intent.plan,
      amount: intent.amount,
      interval: intent.interval,
      status: 'completed',
      payment_method: 'paystack_subscription',
      is_subscription: true,
      created_at: new Date().toISOString()
    });
    return json({
      success: true,
      plan: intent.plan,
      expiresAt: expiresAt.toISOString()
    });
  } catch (err) {
    console.error('verify-paystack crash:', err);
    return json({
      error: 'Internal server error'
    }, 500);
  }
});
