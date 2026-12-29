import { createClient } from 'jsr:@supabase/supabase-js@2';
Deno.serve(async (req)=>{
  try {
    // ---- Parse payload ----
    let payload = {};
    const contentType = req.headers.get('content-type') || '';
    if (contentType.includes('application/json')) {
      payload = await req.json();
    } else if (contentType.includes('application/x-www-form-urlencoded') || contentType.includes('multipart/form-data')) {
      const formData = await req.formData();
      for (const [key, value] of formData.entries())payload[key] = value;
    } else {
      const text = await req.text();
      if (text) {
        try {
          payload = JSON.parse(text);
        } catch (_) {}
      }
    }
    console.log('🕵️ GUMROAD PAYLOAD:', JSON.stringify(payload));
    // ---- Test ping — skip ----
    const isTest = payload.test === true || payload.test === 'true';
    if (isTest) {
      return new Response(JSON.stringify({
        success: true,
        message: 'Test ping ignored'
      }), {
        status: 200,
        headers: {
          'Content-Type': 'application/json'
        }
      });
    }
    // ---- Extract identifiers ----
    const email = String(payload.email || '').trim().toLowerCase();
    const reference = String(payload.reference || payload['custom_fields[reference]'] || payload['url_params[reference]'] || payload.url_params?.reference || payload.custom_fields?.reference || '').trim();
    const gumroadSaleId = payload.sale_id || payload.id || null;
    if (!reference) {
      console.error('❌ Missing reference in Gumroad payload');
      return new Response(JSON.stringify({
        error: 'Missing reference in payload'
      }), {
        status: 400
      });
    }
    const supabaseAdmin = createClient(Deno.env.get('SUPABASE_URL') ?? '', Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '');
    // ---- Look up the payment_intent by reference ----
    const { data: intent, error: intentErr } = await supabaseAdmin.from('payment_intents').select('id, business_id, user_id, plan, interval, amount, status').eq('reference', reference).maybeSingle();
    if (intentErr || !intent) {
      console.error('❌ Payment intent not found for reference:', reference);
      return new Response(JSON.stringify({
        error: 'Payment intent not found'
      }), {
        status: 404
      });
    }
    // 🔒 Idempotent — already completed
    if (intent.status === 'completed') {
      return new Response(JSON.stringify({
        success: true,
        alreadyCompleted: true
      }), {
        status: 200,
        headers: {
          'Content-Type': 'application/json'
        }
      });
    }
    // ---- Duplicate sale protection (by sale_id) ----
    if (gumroadSaleId) {
      const { data: existingTx } = await supabaseAdmin.from('transactions').select('id').eq('reference', gumroadSaleId).maybeSingle();
      if (existingTx) {
        return new Response(JSON.stringify({
          success: true,
          message: 'Sale already processed'
        }), {
          status: 200,
          headers: {
            'Content-Type': 'application/json'
          }
        });
      }
    }
    // ---- Verify plan + interval match the Gumroad product ----
    // (NOT the amount — prices can change, coupons apply, etc.)
    const productName = String(payload.product_name || payload.product_permalink || payload.product_id || '').trim().toLowerCase();
    // Derive plan from Gumroad product name
    let derivedPlan = 'starter';
    if (productName.includes('professional')) derivedPlan = 'professional';
    if (productName.includes('enterprise')) derivedPlan = 'enterprise';
    // Derive interval from Gumroad recurrence + product name
    let derivedInterval = 'monthly';
    const rec = String(payload.recurrence || '').toLowerCase();
    if (rec === 'yearly' || rec === 'biannually' || productName.includes('yearly')) {
      derivedInterval = 'yearly';
    }
    if (intent.plan !== derivedPlan) {
      console.error('❌ Plan mismatch:', {
        intent: intent.plan,
        gumroad: derivedPlan
      });
      return new Response(JSON.stringify({
        error: 'Plan mismatch',
        intent_plan: intent.plan,
        gumroad_plan: derivedPlan
      }), {
        status: 400
      });
    }
    if (intent.interval !== derivedInterval) {
      console.error('❌ Interval mismatch:', {
        intent: intent.interval,
        gumroad: derivedInterval
      });
      return new Response(JSON.stringify({
        error: 'Interval mismatch',
        intent_interval: intent.interval,
        gumroad_interval: derivedInterval
      }), {
        status: 400
      });
    }
    // ---- Device limits by plan ----
    let maxDevices = 1;
    if (intent.plan === 'professional') maxDevices = 3;
    if (intent.plan === 'enterprise') maxDevices = 5;
    // ---- Calculate expiry ----
    const expiryDate = new Date();
    if (intent.interval === 'yearly') expiryDate.setFullYear(expiryDate.getFullYear() + 1);
    else expiryDate.setMonth(expiryDate.getMonth() + 1);
    const nowIso = new Date().toISOString();
    // ---- Activate license ----
    const { error: updateError } = await supabaseAdmin.from('business_info').update({
      license_status: 'active',
      license_plan: intent.plan,
      max_devices: maxDevices,
      license_expires_at: expiryDate.toISOString(),
      license_activated_at: nowIso,
      updated_at: nowIso
    }).eq('id', intent.business_id);
    if (updateError) {
      console.error('❌ DB update error:', updateError);
      return new Response(JSON.stringify({
        error: 'Failed to update license'
      }), {
        status: 500
      });
    }
    // ---- Mark intent completed ----
    await supabaseAdmin.from('payment_intents').update({
      status: 'completed',
      completed_at: nowIso
    }).eq('id', intent.id);
    // ---- Record transaction ----
    const rawPrice = payload.price;
    const paidAmount = rawPrice ? parseFloat(rawPrice) / 100 : intent.amount;
    await supabaseAdmin.from('transactions').insert({
      user_id: intent.user_id,
      business_id: intent.business_id,
      reference: gumroadSaleId || reference,
      plan: intent.plan,
      amount: paidAmount,
      interval: intent.interval,
      status: 'completed',
      payment_method: 'gumroad',
      is_subscription: true,
      created_at: nowIso
    });
    console.log(`✅ Gumroad license activated: ${intent.business_id} → ${intent.plan}/${intent.interval}`);
    return new Response(JSON.stringify({
      success: true,
      business_id: intent.business_id,
      plan: intent.plan,
      interval: intent.interval,
      expires_at: expiryDate.toISOString()
    }), {
      status: 200,
      headers: {
        'Content-Type': 'application/json'
      }
    });
  } catch (error) {
    console.error('💥 WEBHOOK CRASH:', error);
    return new Response(JSON.stringify({
      error: error instanceof Error ? error.message : String(error)
    }), {
      status: 500,
      headers: {
        'Content-Type': 'application/json'
      }
    });
  }
});
