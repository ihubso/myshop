import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import webpush from "npm:web-push@3.6.7";
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-cron-secret"
};
const VAPID_PUBLIC = Deno.env.get("VAPID_PUBLIC_KEY");
const VAPID_PRIVATE = Deno.env.get("VAPID_PRIVATE_KEY");
const VAPID_SUBJECT = Deno.env.get("VAPID_SUBJECT") || "mailto:admin@stocksalesapp.store";
// Guard so a bad env var doesn't crash the whole function at cold start
try {
  webpush.setVapidDetails(VAPID_SUBJECT, VAPID_PUBLIC, VAPID_PRIVATE);
} catch (e) {
  console.error("❌ Invalid VAPID config:", e.message);
}
serve(async (req)=>{
  // ===== CORS preflight =====
  if (req.method === "OPTIONS") {
    return new Response("ok", {
      headers: corsHeaders
    });
  }
  // ===== CRON SECRET AUTH (NEW) =====
  const cronSecret = Deno.env.get("CRON_SECRET");
  const requestSecret = req.headers.get("x-cron-secret");
  if (!cronSecret || requestSecret !== cronSecret) {
    return new Response(JSON.stringify({
      success: false,
      error: "Unauthorized cron request"
    }), {
      status: 401,
      headers: {
        ...corsHeaders,
        "Content-Type": "application/json"
      }
    });
  }
  // ===================================
  const supabase = createClient(Deno.env.get("SUPABASE_URL"), Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"));
  // …rest of your existing logic unchanged…
  const now = new Date();
  const todayISO = now.toISOString().slice(0, 10);
  const nowHHMM = now.toTimeString().slice(0, 5);
  const { data: dueReminders, error: dueErr } = await supabase.from("reminders").select("id, title, message, date, time, user_id, business_id, is_active, status, notified_at").eq("is_active", true).neq("status", "completed").is("notified_at", null).lte("date", todayISO).or(`date.lt.${todayISO},and(date.eq.${todayISO},time.lte.${nowHHMM})`);
  if (dueErr) {
    console.error("Query error:", dueErr);
    return new Response(JSON.stringify({
      success: false,
      error: dueErr.message
    }), {
      status: 500,
      headers: {
        ...corsHeaders,
        "Content-Type": "application/json"
      }
    });
  }
  if (!dueReminders || dueReminders.length === 0) {
    return new Response(JSON.stringify({
      success: true,
      sent: 0
    }), {
      headers: {
        ...corsHeaders,
        "Content-Type": "application/json"
      }
    });
  }
  let sent = 0;
  let failed = 0;
  for (const r of dueReminders){
    const { data: subs, error: subsErr } = await supabase.from("push_subscriptions").select("id, endpoint, p256dh, auth, business_id, user_id").eq("user_id", r.user_id).eq("business_id", r.business_id);
    if (subsErr) {
      console.error(`Failed to fetch subs for reminder ${r.id}:`, subsErr);
      continue;
    }
    if (!subs || subs.length === 0) {
      console.log(`No subscriptions for reminder ${r.id} (user ${r.user_id})`);
      await supabase.from("reminders").update({
        notified_at: new Date().toISOString()
      }).eq("id", r.id);
      continue;
    }
    const payload = JSON.stringify({
      title: r.title || "Reminder",
      body: r.message || "",
      data: {
        type: "reminder",
        reminderId: r.id,
        url: "/shop/"
      }
    });
    const deadSubscriptionIds = [];
    for (const s of subs){
      try {
        await webpush.sendNotification({
          endpoint: s.endpoint,
          keys: {
            p256dh: s.p256dh,
            auth: s.auth
          }
        }, payload);
        sent++;
        console.log(`✅ Sent reminder ${r.id} to ${s.endpoint.slice(0, 50)}…`);
      } catch (err) {
        failed++;
        console.error(`❌ Push failed for subscription ${s.id}:`, {
          statusCode: err.statusCode,
          body: err.body?.toString?.().slice(0, 200),
          endpoint: s.endpoint.slice(0, 60)
        });
        if ([
          404,
          410,
          401,
          403
        ].includes(err.statusCode)) {
          deadSubscriptionIds.push(s.id);
        }
      }
    }
    if (deadSubscriptionIds.length) {
      console.log(`🗑️ Removing ${deadSubscriptionIds.length} dead subscription(s)`);
      await supabase.from("push_subscriptions").delete().in("id", deadSubscriptionIds);
    }
    await supabase.from("reminders").update({
      notified_at: new Date().toISOString()
    }).eq("id", r.id);
  }
  return new Response(JSON.stringify({
    success: true,
    total: dueReminders.length,
    sent,
    failed
  }), {
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json"
    }
  });
});
