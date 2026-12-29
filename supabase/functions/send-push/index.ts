import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
// Web Push library for Deno
import webpush from 'https://esm.sh/web-push@3.6.6';
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS"
};
// Get VAPID keys from environment variables
const VAPID_PUBLIC_KEY = Deno.env.get("VAPID_PUBLIC_KEY") || "";
const VAPID_PRIVATE_KEY = Deno.env.get("VAPID_PRIVATE_KEY") || "";
const VAPID_EMAIL = Deno.env.get("VAPID_EMAIL") || "admin@stockapp.com";
// Configure web-push
if (VAPID_PUBLIC_KEY && VAPID_PRIVATE_KEY) {
  webpush.setVapidDetails(`mailto:${VAPID_EMAIL}`, VAPID_PUBLIC_KEY, VAPID_PRIVATE_KEY);
  console.log("✅ Web-push configured with VAPID keys");
} else {
  console.warn("⚠️ VAPID keys not set. Push notifications will not work!");
}
serve(async (req)=>{
  // Handle CORS preflight
  if (req.method === "OPTIONS") {
    return new Response("ok", {
      headers: corsHeaders
    });
  }
  try {
    // Create Supabase client with service role (bypasses RLS)
    const supabase = createClient(Deno.env.get("SUPABASE_URL") ?? "", Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "");
    // Parse request body
    const body = await req.json();
    const { title, body: notificationBody, type, business_id, user_id, data: extraData, requireInteraction = false, icon = "/myshop/image/logo.jpg", badge = "/myshop/image/200.png" } = body;
    console.log("📨 Push request:", {
      title,
      type,
      business_id,
      user_id
    });
    // Validate required fields
    if (!title || !notificationBody) {
      return new Response(JSON.stringify({
        error: "Missing title or body"
      }), {
        status: 400,
        headers: {
          ...corsHeaders,
          "Content-Type": "application/json"
        }
      });
    }
    // Build query to get push subscriptions
    let query = supabase.from("push_subscriptions").select("*");
    if (business_id) {
      query = query.eq("business_id", business_id);
    }
    if (user_id) {
      query = query.eq("user_id", user_id);
    }
    // Only get recent subscriptions (last 30 days)
    const thirtyDaysAgo = new Date();
    thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);
    query = query.gte("created_at", thirtyDaysAgo.toISOString());
    const { data: subscriptions, error: fetchError } = await query;
    if (fetchError) {
      console.error("Error fetching subscriptions:", fetchError);
      return new Response(JSON.stringify({
        error: fetchError.message
      }), {
        status: 500,
        headers: {
          ...corsHeaders,
          "Content-Type": "application/json"
        }
      });
    }
    if (!subscriptions || subscriptions.length === 0) {
      console.log("No active push subscriptions found");
      return new Response(JSON.stringify({
        success: true,
        message: "No subscriptions found",
        count: 0
      }), {
        headers: {
          ...corsHeaders,
          "Content-Type": "application/json"
        }
      });
    }
    console.log(`📱 Found ${subscriptions.length} push subscriptions`);
    // Prepare notification payload
    const payload = JSON.stringify({
      title: title,
      body: notificationBody,
      type: type || "general",
      url: extraData?.url || "/shop/",
      requireInteraction: requireInteraction,
      icon: icon,
      badge: badge,
      timestamp: Date.now(),
      data: extraData || {}
    });
    // Send notifications to all subscriptions
    const results = await Promise.allSettled(subscriptions.map(async (subscription)=>{
      try {
        const pushSubscription = {
          endpoint: subscription.endpoint,
          keys: {
            p256dh: subscription.p256dh,
            auth: subscription.auth
          }
        };
        const options = {
          vapidDetails: {
            subject: `mailto:${VAPID_EMAIL}`,
            publicKey: VAPID_PUBLIC_KEY,
            privateKey: VAPID_PRIVATE_KEY
          },
          TTL: 86400 // 24 hours
        };
        await webpush.sendNotification(pushSubscription, payload, options);
        console.log(`✅ Push sent to: ${subscription.endpoint.substring(0, 50)}...`);
        return {
          success: true,
          endpoint: subscription.endpoint
        };
      } catch (error) {
        console.error(`❌ Push failed for ${subscription.endpoint}:`, error.message);
        // If subscription is expired/invalid, delete it
        if (error.statusCode === 410 || error.message.includes("expired")) {
          console.log(`🗑️ Removing expired subscription: ${subscription.endpoint}`);
          await supabase.from("push_subscriptions").delete().eq("endpoint", subscription.endpoint);
        }
        return {
          success: false,
          endpoint: subscription.endpoint,
          error: error.message
        };
      }
    }));
    const successful = results.filter((r)=>r.status === "fulfilled" && r.value?.success).length;
    const failed = results.length - successful;
    console.log(`📊 Push results: ${successful} sent, ${failed} failed`);
    return new Response(JSON.stringify({
      success: true,
      total: subscriptions.length,
      successful: successful,
      failed: failed,
      message: `Sent ${successful} of ${subscriptions.length} notifications`
    }), {
      headers: {
        ...corsHeaders,
        "Content-Type": "application/json"
      }
    });
  } catch (error) {
    console.error("🔥 Edge function error:", error);
    return new Response(JSON.stringify({
      error: error.message
    }), {
      status: 500,
      headers: {
        ...corsHeaders,
        "Content-Type": "application/json"
      }
    });
  }
});
