import { createClient } from 'jsr:@supabase/supabase-js@2';
Deno.serve(async (req)=>{
  try {
    // 1. Read the raw body (needed for signature verification)
    const rawBody = await req.text();
    if (!rawBody) {
      return new Response(JSON.stringify({
        error: 'Empty body'
      }), {
        status: 400
      });
    }
    const signature = req.headers.get('x-paystack-signature');
    const secret = Deno.env.get('PAYSTACK_SECRET_KEY') ?? '';
    // 2. Verify signature
    if (signature && secret) {
      const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), {
        name: "HMAC",
        hash: "SHA-512"
      }, false, [
        "sign"
      ]);
      const sig = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(rawBody));
      const hash = Array.from(new Uint8Array(sig)).map((b)=>b.toString(16).padStart(2, '0')).join('');
      if (hash !== signature) {
        console.error("❌ Invalid Paystack signature");
        return new Response(JSON.stringify({
          error: 'Invalid signature'
        }), {
          status: 401
        });
      }
    }
    // 3. Parse
    const payload = JSON.parse(rawBody);
    const event = payload.event;
    const data = payload.data;
    console.log("🕵️ PAYSTACK EVENT:", event);
    if (event === 'ping' || !event) {
      return new Response(JSON.stringify({
        success: true,
        message: 'Ping received'
      }), {
        status: 200
      });
    }
    if (event !== 'charge.success') {
      return new Response(JSON.stringify({
        message: 'Ignored non-success event'
      }), {
        status: 200
      });
    }
    // 4. Look up the payment_intent by reference — trusted source
    const reference = data.reference;
    const email = data.customer?.email;
    const supabaseAdmin = createClient(Deno.env.get('SUPABASE_URL') ?? '', Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '');
    const { data: intent, error: intentErr } = await supabaseAdmin.from('payment_intents').select('id, business_id, user_id, plan, interval, amount, status').eq('reference', reference).maybeSingle();
    if (intentErr || !intent) {
      console.error('❌ Payment intent not found:', reference);
      return new Response(JSON.stringify({
        error: 'Payment intent not found'
      }), {
        status: 404
      });
    }
    // 🔒 Idempotent
    if (intent.status === 'completed') {
      return new Response(JSON.stringify({
        success: true,
        alreadyCompleted: true
      }), {
        status: 200
      });
    }
    // 🔒 Amount verification
    const verifiedAmount = Number(data.amount || 0);
    const expectedAmount = Math.round(Number(intent.amount) * 100);
    if (verifiedAmount !== expectedAmount) {
      console.error('❌ Amount mismatch:', {
        expected: expectedAmount,
        got: verifiedAmount
      });
      return new Response(JSON.stringify({
        error: 'Amount mismatch'
      }), {
        status: 400
      });
    }
    // 5. Device limit by plan
    let maxDevices = 1;
    if (intent.plan === 'professional') maxDevices = 3;
    if (intent.plan === 'enterprise') maxDevices = 5;
    // 6. Calculate expiry
    const expiryDate = new Date();
    if (intent.interval === 'yearly') expiryDate.setFullYear(expiryDate.getFullYear() + 1);
    else expiryDate.setMonth(expiryDate.getMonth() + 1);
    // 7. Activate the license
    const { error: updateError } = await supabaseAdmin.from('business_info').update({
      license_status: 'active',
      license_plan: intent.plan,
      max_devices: maxDevices,
      license_expires_at: expiryDate.toISOString(),
      license_activated_at: new Date().toISOString()
    }).eq('id', intent.business_id);
    if (updateError) {
      console.error("❌ DB update error:", updateError);
      return new Response(JSON.stringify({
        error: 'DB update failed'
      }), {
        status: 500
      });
    }
    // 8. Mark intent as completed
    await supabaseAdmin.from('payment_intents').update({
      status: 'completed',
      completed_at: new Date().toISOString()
    }).eq('id', intent.id);
    // 9. Save transaction record
    await supabaseAdmin.from('transactions').insert({
      user_id: intent.user_id,
      business_id: intent.business_id,
      reference: reference,
      plan: intent.plan,
      amount: intent.amount,
      interval: intent.interval,
      status: 'completed',
      payment_method: 'paystack_subscription',
      is_subscription: true,
      created_at: new Date().toISOString()
    });
    console.log("✅ Paystack license activated:", {
      business_id: intent.business_id,
      plan: intent.plan
    });
    return new Response(JSON.stringify({
      success: true
    }), {
      status: 200
    });
  } catch (error) {
    console.error("💥 WEBHOOK CRASH:", error);
    return new Response(JSON.stringify({
      error: error.message
    }), {
      status: 500
    });
  }
});
