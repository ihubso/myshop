import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import webpush from "https://esm.sh/web-push@3.6.6";
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS, GET"
};
const APP_ORIGIN = Deno.env.get("APP_ORIGIN") || "https://www.myshop.stocksalesapp.store";
const VAPID_PUBLIC_KEY = Deno.env.get("VAPID_PUBLIC_KEY") || "BGsnVtE_LX3ZR7w1eQteqQ8ehFSRkrPdV_KRZZ8169TLa4wZcC6M6ApMEMiFsMW-dnsDH9icUycPRTqUKxwJwWo";
const VAPID_PRIVATE_KEY = Deno.env.get("VAPID_PRIVATE_KEY") || "";
const VAPID_EMAIL = Deno.env.get("VAPID_EMAIL") || "admin@stockapp.com";
const supabaseUrl = Deno.env.get("SUPABASE_URL") || "";
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
// --------------------------------------------------
// LANGUAGE TEMPLATES
// --------------------------------------------------
const notificationTemplates = {
  en: {
    sale: (u, p, a)=>({
        title: "💰 New Sale!",
        message: `${u} sold ${p} for ${a.toLocaleString()} CFA`
      }),
    task: (t)=>({
        title: "📋 New Task",
        message: t || "New task assigned"
      }),
    reminder: (t)=>({
        title: "🔔 Reminder",
        message: t || "You have a new reminder"
      }),
    low_stock: (n, q)=>({
        title: "⚠️ Low Stock Alert",
        message: `${n} has only ${q} left!`
      })
  },
  fr: {
    sale: (u, p, a)=>({
        title: "💰 Nouvelle Vente !",
        message: `${u} a vendu ${p} pour ${a.toLocaleString()} CFA`
      }),
    task: (t)=>({
        title: "📋 Nouvelle Tâche",
        message: t || "Nouvelle tâche assignée"
      }),
    reminder: (t)=>({
        title: "🔔 Rappel",
        message: t || "Vous avez un nouveau rappel"
      }),
    low_stock: (n, q)=>({
        title: "⚠️ Alerte Stock Faible",
        message: `${n} n'a plus que ${q} en stock !`
      })
  },
  sw: {
    sale: (u, p, a)=>({
        title: "💰 Mauzo Mapya!",
        message: `${u} ameuza ${p} kwa ${a.toLocaleString()} CFA`
      }),
    task: (t)=>({
        title: "📋 Kazi Mpya",
        message: t || "Kazi mpya imetengwa"
      }),
    reminder: (t)=>({
        title: "🔔 Kikumbusho",
        message: t || "Una kikumbusho kipya"
      }),
    low_stock: (n, q)=>({
        title: "⚠️ Tahadhari ya Bidhaa Chache",
        message: `${n} imesalia ${q} tu!`
      })
  },
  hi: {
    sale: (u, p, a)=>({
        title: "💰 नई बिक्री!",
        message: `${u} ने ${p} को ${a.toLocaleString()} CFA में बेचा`
      }),
    task: (t)=>({
        title: "📋 नया कार्य",
        message: t || "नया कार्य सौंपा गया"
      }),
    reminder: (t)=>({
        title: "🔔 अनुस्मारक",
        message: t || "आपके पास एक नया अनुस्मारक है"
      }),
    low_stock: (n, q)=>({
        title: "⚠️ कम स्टॉक अलर्ट",
        message: `${n} में केवल ${q} बचा है!`
      })
  },
  ms: {
    sale: (u, p, a)=>({
        title: "💰 Jualan Baru!",
        message: `${u} menjual ${p} dengan harga ${a.toLocaleString()} CFA`
      }),
    task: (t)=>({
        title: "📋 Tugasan Baru",
        message: t || "Tugasan baru diberikan"
      }),
    reminder: (t)=>({
        title: "🔔 Peringatan",
        message: t || "Anda mempunyai peringatan baharu"
      }),
    low_stock: (n, q)=>({
        title: "⚠️ Tahap Stok Rendah",
        message: `${n} hanya tinggal ${q} sahaja!`
      })
  },
  ar: {
    sale: (u, p, a)=>({
        title: "💰 بيع جديد!",
        message: `${u} باع ${p} بمبلغ ${a.toLocaleString()} CFA`
      }),
    task: (t)=>({
        title: "📋 مهمة جديدة",
        message: t || "تم تعيين مهمة جديدة"
      }),
    reminder: (t)=>({
        title: "🔔 تذكير",
        message: t || "لديك تذكير جديد"
      }),
    low_stock: (n, q)=>({
        title: "⚠️ تنبيه مخزون منخفض",
        message: `لم يتبق من ${n} سوى ${q} فقط!`
      })
  },
  es: {
    sale: (u, p, a)=>({
        title: "💰 ¡Nueva Venta!",
        message: `${u} vendió ${p} por ${a.toLocaleString()} CFA`
      }),
    task: (t)=>({
        title: "📋 Nueva Tarea",
        message: t || "Nueva tarea asignada"
      }),
    reminder: (t)=>({
        title: "🔔 Recordatorio",
        message: t || "Tienes un nuevo recordatorio"
      }),
    low_stock: (n, q)=>({
        title: "⚠️ Alerta de Stock Bajo",
        message: `¡${n} solo tiene ${q} restantes!`
      })
  },
  "zh-CN": {
    sale: (u, p, a)=>({
        title: "💰 新销售！",
        message: `${u} 以 ${a.toLocaleString()} CFA 的价格售出了 ${p}`
      }),
    task: (t)=>({
        title: "📋 新任务",
        message: t || "已分配新任务"
      }),
    reminder: (t)=>({
        title: "🔔 提醒",
        message: t || "您有一个新提醒"
      }),
    low_stock: (n, q)=>({
        title: "⚠️ 低库存警报",
        message: `${n} 仅剩 ${q} 件！`
      })
  }
};
const appTitles = {
  en: "Open App",
  fr: "Ouvrir l'app",
  es: "Abrir App",
  sw: "Fungua App",
  hi: "ऐप खोलें",
  ms: "Buka App",
  ar: "فتح التطبيق",
  "zh-CN": "打开应用"
};
// --------------------------------------------------
// HELPERS
// --------------------------------------------------
function jsonResponse(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json"
    }
  });
}
async function sha256Hex(input) {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(input));
  return Array.from(new Uint8Array(digest)).map((b)=>b.toString(16).padStart(2, "0")).join("");
}
// --------------------------------------------------
// SESSION AUTHENTICATION
// --------------------------------------------------
async function authenticateSession(supabase, sessionToken) {
  if (typeof sessionToken !== "string" || sessionToken.trim().length < 20 || sessionToken.length > 4096) {
    return {
      valid: false,
      error: "Missing or invalid session token"
    };
  }
  const tokenHash = await sha256Hex(sessionToken);
  const { data: session, error } = await supabase.from("user_sessions").select("user_id, business_id, revoked_at, expires_at").eq("token", tokenHash).maybeSingle();
  if (error) {
    console.error("Session lookup failed:", error.message);
    return {
      valid: false,
      error: "Session verification failed",
      serverError: true
    };
  }
  if (!session) {
    return {
      valid: false,
      error: "Invalid session"
    };
  }
  if (session.revoked_at) {
    return {
      valid: false,
      error: "Session has been revoked"
    };
  }
  if (!session.expires_at || new Date(session.expires_at).getTime() <= Date.now()) {
    return {
      valid: false,
      error: "Session has expired"
    };
  }
  if (typeof session.business_id !== "string" || !UUID_RE.test(session.business_id)) {
    return {
      valid: false,
      error: "Invalid business associated with session"
    };
  }
  return {
    valid: true,
    userId: session.user_id,
    businessId: session.business_id
  };
}
// --------------------------------------------------
// BUSINESS LANGUAGE
// --------------------------------------------------
async function getBusinessLanguage(supabase, businessId) {
  try {
    const { data, error } = await supabase.from("business_info").select("language").eq("id", businessId).maybeSingle();
    if (error) {
      console.error("Business language lookup failed:", error.message);
      return "en";
    }
    const language = data?.language || "en";
    return notificationTemplates[language] ? language : "en";
  } catch (error) {
    console.error("Language lookup failed:", error);
    return "en";
  }
}
// Only allow notification URLs on your own application origin.
function getSafeNotificationUrl(value) {
  try {
    if (typeof value !== "string" || !value.trim()) {
      return `${APP_ORIGIN}/shop/`;
    }
    const parsed = new URL(value, APP_ORIGIN);
    const allowed = new URL(APP_ORIGIN);
    if (parsed.origin !== allowed.origin) {
      return `${APP_ORIGIN}/shop/`;
    }
    return parsed.toString();
  } catch  {
    return `${APP_ORIGIN}/shop/`;
  }
}
// --------------------------------------------------
// VAPID CONFIGURATION
// --------------------------------------------------
if (VAPID_PUBLIC_KEY && VAPID_PRIVATE_KEY) {
  webpush.setVapidDetails(`mailto:${VAPID_EMAIL}`, VAPID_PUBLIC_KEY, VAPID_PRIVATE_KEY);
  console.log("Web Push configured.");
} else {
  console.error("VAPID keys are missing. Push delivery is disabled.");
}
// --------------------------------------------------
// MAIN EDGE FUNCTION
// --------------------------------------------------
serve(async (req)=>{
  if (req.method === "OPTIONS") {
    return new Response("ok", {
      headers: corsHeaders
    });
  }
  if (req.method === "GET") {
    return jsonResponse({
      status: "healthy",
      message: "NOTIFYME is running",
      timestamp: new Date().toISOString()
    });
  }
  if (req.method !== "POST") {
    return jsonResponse({
      success: false,
      error: "Method not allowed"
    }, 405);
  }
  try {
    if (!supabaseUrl || !serviceRoleKey) {
      console.error("Supabase environment variables are missing.");
      return jsonResponse({
        success: false,
        error: "Server configuration error"
      }, 500);
    }
    if (!VAPID_PRIVATE_KEY) {
      return jsonResponse({
        success: false,
        error: "Push notification service is not configured"
      }, 503);
    }
    const contentType = req.headers.get("content-type") || "";
    if (!contentType.toLowerCase().includes("application/json")) {
      return jsonResponse({
        success: false,
        error: "Content-Type must be application/json"
      }, 400);
    }
    let body;
    try {
      body = await req.json();
    } catch  {
      return jsonResponse({
        success: false,
        error: "Invalid JSON request"
      }, 400);
    }
    if (!body || typeof body !== "object" || Array.isArray(body)) {
      return jsonResponse({
        success: false,
        error: "Invalid request body"
      }, 400);
    }
    // Do not log body: it contains the session token.
    console.log("NOTIFYME request received:", {
      type: typeof body.type === "string" ? body.type : "unknown",
      hasSessionToken: Boolean(body.sessionToken)
    });
    const supabase = createClient(supabaseUrl, serviceRoleKey, {
      auth: {
        autoRefreshToken: false,
        persistSession: false
      }
    });
    // ----------------------------------------------
    // REQUIRE A VALID SESSION FOR EVERY REQUEST
    // ----------------------------------------------
    const auth = await authenticateSession(supabase, body.sessionToken);
    if (!auth.valid) {
      return jsonResponse({
        success: false,
        error: auth.error
      }, auth.serverError ? 500 : 401);
    }
    // This is the ONLY business ID used by this function.
    // Never use body.business_id.
    const businessId = auth.businessId;
    console.log("Authenticated notification request:", {
      userId: auth.userId,
      businessId
    });
    // ----------------------------------------------
    // PREPARE NOTIFICATION
    // ----------------------------------------------
    const type = body.type;
    if (typeof type !== "string" || !type.trim() || type.length > 80 || type === "INSERT" || type === "UPDATE") {
      return jsonResponse({
        success: false,
        error: "Invalid notification type"
      }, 400);
    }
    const language = await getBusinessLanguage(supabase, businessId);
    const templates = notificationTemplates[language] || notificationTemplates.en;
    let title = "";
    let message = "";
    let notificationData = {};
    const data = body.data && typeof body.data === "object" && !Array.isArray(body.data) ? body.data : {};
    if (type === "sale") {
      const username = String(data.username || "Someone");
      const productName = String(data.productName || "a product");
      const rawAmount = Number(data.amount || 0);
      const amount = Number.isFinite(rawAmount) ? rawAmount : 0;
      const notification = templates.sale(username, productName, amount);
      title = notification.title;
      message = notification.message;
      const receiptId = data.receiptId ? String(data.receiptId) : "";
      const baseUrl = `${APP_ORIGIN}/shop/`;
      const saleUrl = receiptId ? `${baseUrl}?open_receipt=${encodeURIComponent(receiptId)}` : baseUrl;
      notificationData = {
        saleId: data.saleId || null,
        receiptId: receiptId || null,
        type: "sale",
        language,
        url: saleUrl,
        customUrl: saleUrl
      };
    } else if (type === "task") {
      const notification = templates.task(String(data.title || "New task assigned"));
      title = notification.title;
      message = notification.message;
      notificationData = {
        taskId: data.taskId || null,
        type: "task",
        language,
        url: `${APP_ORIGIN}/shop/`
      };
    } else if (type === "reminder") {
      const notification = templates.reminder(String(data.title || "You have a new reminder"));
      title = notification.title;
      message = notification.message;
      notificationData = {
        reminderId: data.reminderId || null,
        type: "reminder",
        language,
        url: `${APP_ORIGIN}/shop/`
      };
    } else if (type === "low_stock") {
      const itemName = String(data.itemName || data.name || "Product");
      const rawQuantity = Number(data.quantity ?? 0);
      const quantity = Number.isFinite(rawQuantity) ? rawQuantity : 0;
      const notification = templates.low_stock(itemName, quantity);
      title = notification.title;
      message = notification.message;
      notificationData = {
        itemId: data.itemId || null,
        type: "low_stock",
        language,
        url: `${APP_ORIGIN}/shop/`
      };
    } else {
      // Other custom notification types.
      title = String(body.title || "");
      message = String(body.body || "");
      const safeUrl = getSafeNotificationUrl(body.customUrl || data.customUrl || data.url);
      notificationData = {
        type,
        language,
        ...data,
        url: safeUrl,
        customUrl: safeUrl
      };
    }
    if (!title.trim() || !message.trim()) {
      return jsonResponse({
        success: false,
        error: "Notification title or message is missing"
      }, 400);
    }
    if (title.length > 200 || message.length > 2000) {
      return jsonResponse({
        success: false,
        error: "Notification text is too long"
      }, 400);
    }
    // ----------------------------------------------
    // GET ONLY THIS BUSINESS'S SUBSCRIPTIONS
    // ----------------------------------------------
    const { data: subscriptions, error: subError } = await supabase.from("push_subscriptions").select("endpoint, p256dh, auth").eq("business_id", businessId);
    if (subError) {
      console.error("Subscription lookup failed:", subError.message);
      return jsonResponse({
        success: false,
        error: "Could not retrieve push subscriptions"
      }, 500);
    }
    if (!subscriptions || subscriptions.length === 0) {
      return jsonResponse({
        success: true,
        message: "No subscribers found",
        total: 0,
        sent: 0,
        failed: 0,
        language
      });
    }
    // ----------------------------------------------
    // SEND PUSH NOTIFICATIONS
    // ----------------------------------------------
    const notificationUrl = getSafeNotificationUrl(notificationData.url || notificationData.customUrl);
    const requireInteraction = [
      "sale",
      "low_stock",
      "due_date_reminder",
      "credit_sale_alert"
    ].includes(type);
    const payload = JSON.stringify({
      title,
      body: message,
      icon: "https://www.stocksalesapp.store/image/logo.jpg",
      badge: "https://www.stocksalesapp.store/image/200.png",
      vibrate: [
        200,
        100,
        200
      ],
      requireInteraction,
      actions: [
        {
          action: "open",
          title: appTitles[language] || appTitles.en
        }
      ],
      data: {
        ...notificationData,
        url: notificationUrl,
        customUrl: notificationUrl,
        timestamp: Date.now(),
        language
      }
    });
    const results = await Promise.allSettled(subscriptions.map(async (sub)=>{
      try {
        const pushSubscription = {
          endpoint: sub.endpoint,
          keys: {
            p256dh: sub.p256dh,
            auth: sub.auth
          }
        };
        await webpush.sendNotification(pushSubscription, payload);
        return {
          success: true
        };
      } catch (error) {
        const statusCode = error?.statusCode;
        console.error("Push delivery failed:", {
          statusCode,
          message: error?.message
        });
        if (statusCode === 404 || statusCode === 410) {
          // Delete only the expired subscription endpoint.
          await supabase.from("push_subscriptions").delete().eq("endpoint", sub.endpoint).eq("business_id", businessId);
        }
        return {
          success: false,
          error: error?.message || "Push delivery failed"
        };
      }
    }));
    const sent = results.filter((r)=>r.status === "fulfilled" && r.value?.success).length;
    const failed = results.length - sent;
    console.log("Notification delivery completed:", {
      type,
      total: subscriptions.length,
      sent,
      failed
    });
    return jsonResponse({
      success: true,
      total: subscriptions.length,
      sent,
      failed,
      language
    });
  } catch (error) {
    console.error("NOTIFYME error:", error?.message || error);
    return jsonResponse({
      success: false,
      error: "Notification processing failed"
    }, 500);
  }
});
