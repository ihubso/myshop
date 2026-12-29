import { createClient } from "jsr:@supabase/supabase-js@2";
import bcrypt from "npm:bcryptjs@2.4.3";
// ═══════════════════════════════════════════════════════════════════════
// CORS
// ═══════════════════════════════════════════════════════════════════════
const ALLOWED_ORIGINS = new Set([
  "https://invent.suctech.store",
  "http://localhost:5500",
  "https://storefront-mauve-one.vercel.app",
  "https://storefront.stocksalesapp.store"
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
// ═══════════════════════════════════════════════════════════════════════
// ACCESS LISTS
// ═══════════════════════════════════════════════════════════════════════
const DENY_LIST = new Set([
  "rls_auto_enable",
  "emit_business_event",
  "emit_user_role_change",
  "emit_supermarket_settings_change",
  "emit_dashboard_prefs_change",
  "assert_session",
  "assert_session_user",
  "cleanup_old_notifications",
  "set_current_context",
  "set_current_user",
  "fix_business_rls",
  "activate_license_secure",
  "exec",
  "exec_sql",
  "execute",
  "query",
  "raw_query",
  "pg_read_file",
  "pg_write_file",
  "pg_sleep",
  "pg_terminate_backend",
  "set_config",
  "current_setting",
  "dblink",
  "lo_import",
  "lo_export"
]);
const ALLOWED_SECURE = new Set([
  "upsert_push_subscription_secure",
  "upsert_user_backup_secure",
  "get_dashboard_data_secure",
  "get_user_backup_secure",
  'has_security_questions_secure',
  "get_payment_intent_by_reference_secure",
  "create_payment_intent_secure",
  "regenerate_meta_feed_token_secure",
  "get_storefront_by_slug",
  "search_marketplace_products_secure",
  "get_marketplace_categories_secure",
  "get_product_public_secure",
  "get_marketplace_feed_secure",
  "get_all_storefronts_secure",
  "search_storefronts_secure",
  "get_marketplace_stats_secure",
  "update_storefront_settings_secure",
  "get_my_storefront_settings_secure",
  "check_slug_available_secure",
  "toggle_storefront_product_secure",
  "upsert_push_subscription_secure",
  "get_my_storefront_products_secure",
  "insert_credit_sale_secure",
  "insert_customer_receipt_secure",
  "insert_expense_secure",
  "insert_loan_secure",
  "insert_notification_secure",
  "insert_refund_secure",
  "insert_reminder_secure",
  "insert_sale_secure",
  "insert_sales_bulk_secure",
  "insert_stock_history_secure",
  "insert_stock_secure",
  "insert_task_secure",
  "get_license_info_secure",
  "check_email_exists_secure",
  "check_username_exists_secure",
  "get_available_usernames_secure",
  "get_user_by_email_secure",
  "get_user_by_id_secure",
  "get_user_by_singlebyourytid_secure",
  "get_user_by_username_secure",
  "get_user_profile_secure",
  "get_user_secure",
  "get_users_by_role_secure",
  "get_users_for_business_secure",
  "get_admin_profile_secure",
  "update_user_secure",
  "update_user_profile_secure",
  "update_user_role_secure",
  "delete_user_secure",
  "check_and_record_device_visit_secure",
  "get_business_info_secure",
  "get_business_info_by_id_secure",
  "update_business_info_secure",
  "insert_business_info_secure",
  "get_active_device_fingerprints_secure",
  "get_active_devices_secure",
  "upsert_active_device_secure",
  "clear_active_devices_secure",
  "delete_active_device_secure",
  "logout_all_sessions_secure",
  "insert_stock_secure",
  "update_stock_secure",
  "delete_stock_secure",
  "get_stock_history_secure",
  "insert_stock_history_secure",
  "get_exchange_products_secure",
  "insert_sale_secure",
  "insert_sales_bulk_secure",
  "get_sale_by_id_secure",
  "get_sales_by_date_range_secure",
  "get_sales_by_receipt_id_secure",
  "update_sales_by_receipt_id_secure",
  "get_filtered_sales_receipts_secure",
  "insert_credit_sale_secure",
  "update_credit_sale_secure",
  "get_credit_sales_secure",
  "get_credit_sale_by_receipt_id_secure",
  "get_filtered_credit_sales_secure",
  "get_all_customers_secure",
  "search_customers_secure",
  "search_customer_suggestions_secure",
  "get_customer_receipt_secure",
  "get_customer_receipts_list_secure",
  "get_customer_transactions_secure",
  "insert_customer_receipt_secure",
  "update_customer_receipt_secure",
  "get_filtered_customer_receipts_secure",
  "get_filtered_combined_receipts_secure",
  "get_transaction_detail_secure",
  "insert_loan_secure",
  "update_loan_secure",
  "get_loan_by_id_secure",
  "get_loans_secure",
  "get_personal_loans_secure",
  "insert_expense_secure",
  "get_expenses_secure",
  "insert_task_secure",
  "update_task_secure",
  "delete_task_secure",
  "get_tasks_secure",
  "clear_completed_tasks_secure",
  "upsert_note_secure",
  "delete_note_secure",
  "get_notes_secure",
  "insert_reminder_secure",
  "update_reminder_secure",
  "delete_reminder_secure",
  "get_reminders_secure",
  "insert_notification_secure",
  "mark_notification_read_secure",
  "get_notification_secure",
  "get_notifications_secure",
  "upsert_push_subscription_secure",
  "upsert_user_backup_secure",
  "get_user_backup_secure",
  "insert_refund_secure",
  "update_business_info_secure",
  "update_stock_description_secure",
  "create_push_subscription_secure",
  "toggle_stock_featured_secure",
  "get_refunds_list_secure",
  "insert_credit_sale_secure"
]);
const PROXYABLE_NON_SECURE = new Set([
  "get_stock_for_business",
  "get_grouped_subcategories",
  "get_subcategory_analytics",
  "process_supermarket_checkout"
]);
const ROLE_GATES = {
  update_stock_description_secure: [
    "administrator",
    "manager"
  ],
  toggle_stock_featured_secure: [
    "administrator",
    "manager"
  ],
  update_user_role_secure: [
    "administrator"
  ],
  delete_user_secure: [
    "administrator"
  ],
  update_user_secure: [
    "administrator"
  ],
  update_user_profile_secure: [
    "administrator"
  ],
  update_business_info_secure: [
    "administrator"
  ],
  clear_active_devices_secure: [
    "administrator"
  ],
  clear_completed_tasks_secure: [
    "administrator",
    "manager"
  ],
  delete_stock_secure: [
    "administrator",
    "manager"
  ],
  insert_stock_secure: [
    "administrator",
    "manager"
  ],
  update_stock_secure: [
    "administrator",
    "manager"
  ],
  insert_refund_secure: [
    "administrator"
  ],
  update_storefront_settings_secure: [
    "administrator",
    "manager"
  ],
  get_my_storefront_settings_secure: [
    "administrator",
    "manager"
  ],
  toggle_storefront_product_secure: [
    "administrator",
    "manager"
  ],
  get_my_storefront_products_secure: [
    "administrator",
    "manager"
  ],
  get_refunds_list_secure: [
    "administrator",
    "manager"
  ],
  get_business_info_secure: [
    "administrator",
    "manager",
    "cashier",
    "sales"
  ]
};
// ── Which params are forced from the session, and which RPCs accept them ──
const FORCE_FROM_SESSION = {
  p_business_id: "business_id",
  p_user_id: "user_id",
  p_token: "token"
};
// Actions that take NO session (public/storefront endpoints)
const NEEDS_NO_SESSION = new Set([
  "check_email_exists_secure",
  "get_all_storefronts_secure",
  "search_storefronts_secure",
  "get_marketplace_stats_secure",
  "search_marketplace_products_secure",
  "get_marketplace_categories_secure",
  "check_slug_available_secure",
  "check_username_exists_secure",
  "get_product_public_secure",
  "get_marketplace_feed_secure",
  "get_available_usernames_secure",
  "get_storefront_by_slug"
]);
// Default forced params for every session-required action.
const DEFAULT_FORCED = [
  "p_business_id"
];
// Explicit per-action overrides (add actions that take p_token instead of p_user_id, etc.)
const RPC_FORCED_PARAMS = {
  get_business_info_secure: [
    "p_business_id"
  ],
  get_business_info_by_id_secure: [
    "p_business_id"
  ],
  insert_sale_secure: [
    "p_business_id"
  ],
  insert_sales_bulk_secure: [
    "p_business_id",
    "p_user_id"
  ],
  insert_stock_secure: [
    "p_business_id",
    "p_user_id"
  ],
  insert_stock_history_secure: [
    "p_business_id",
    "p_user_id"
  ],
  insert_credit_sale_secure: [
    "p_business_id",
    "p_user_id"
  ],
  insert_customer_receipt_secure: [
    "p_business_id",
    "p_user_id"
  ],
  insert_expense_secure: [
    "p_business_id",
    "p_user_id"
  ],
  insert_loan_secure: [
    "p_business_id",
    "p_user_id"
  ],
  insert_notification_secure: [
    "p_business_id",
    "p_user_id"
  ],
  insert_refund_secure: [
    "p_business_id",
    "p_user_id"
  ],
  insert_reminder_secure: [
    "p_business_id",
    "p_user_id"
  ],
  insert_task_secure: [
    "p_business_id",
    "p_user_id"
  ],
  insert_business_info_secure: [
    "p_business_id"
  ],
  update_user_secure: [
    "p_business_id"
  ],
  update_user_profile_secure: [
    "p_business_id"
  ],
  update_user_role_secure: [
    "p_business_id"
  ],
  delete_user_secure: [
    "p_business_id"
  ],
  check_and_record_device_visit_secure: [
    "p_business_id",
    "p_user_id"
  ],
  get_user_secure: [
    "p_business_id",
    "p_user_id"
  ],
  get_notes_secure: [
    "p_user_id"
  ],
  delete_note_secure: [
    "p_user_id"
  ],
  delete_active_device_secure: [
    "p_business_id"
  ],
  create_push_subscription_secure: [
    "p_business_id",
    "p_user_id"
  ],
  get_user_by_singlebyourytid_secure: [
    "p_business_id"
  ],
  create_payment_intent_secure: [
    "p_business_id",
    "p_user_id"
  ],
  get_payment_intent_by_reference_secure: [
    "p_business_id"
  ],
  get_dashboard_data_secure: [
    "p_business_id"
  ],
  clear_active_devices_secure: [
    "p_business_id"
  ],
  clear_completed_tasks_secure: [
    "p_business_id"
  ],
  update_customer_receipt_secure: [
    "p_business_id"
  ],
  update_business_info_secure: [
    "p_business_id"
  ],
  update_loan_secure: [
    "p_business_id"
  ],
  update_reminder_secure: [
    "p_business_id"
  ],
  update_sales_by_receipt_id_secure: [
    "p_business_id"
  ],
  update_stock_secure: [
    "p_business_id"
  ],
  update_task_secure: [
    "p_business_id"
  ],
  upsert_active_device_secure: [
    "p_business_id"
  ],
  upsert_note_secure: [
    "p_user_id",
    "p_business_id"
  ],
  upsert_push_subscription_secure: [
    "p_user_id",
    "p_business_id"
  ],
  upsert_user_backup_secure: [
    "p_user_id",
    "p_business_id"
  ],
  delete_reminder_secure: [
    "p_business_id"
  ],
  delete_stock_secure: [
    "p_business_id"
  ],
  delete_task_secure: [
    "p_business_id"
  ],
  get_credit_sale_by_receipt_id_secure: [
    "p_business_id"
  ],
  get_credit_sales_secure: [
    "p_business_id"
  ],
  get_customer_receipts_list_secure: [
    "p_business_id"
  ],
  get_customer_transactions_secure: [
    "p_business_id"
  ],
  get_expenses_secure: [
    "p_business_id"
  ],
  get_filtered_credit_sales_secure: [
    "p_business_id"
  ],
  get_filtered_customer_receipts_secure: [
    "p_business_id"
  ],
  get_sale_by_id_secure: [
    "p_business_id"
  ],
  get_transaction_detail_secure: [
    "p_business_id"
  ],
  get_license_info_secure: [
    "p_business_id"
  ],
  has_security_questions_secure: [
    "p_user_id",
    "p_business_id"
  ]
};
// ── Feature flag: reject client-sent business_id once frontend is updated ──
const REJECT_CLIENT_BUSINESS_ID = true; // ← set to true after Step 3 deploys
// ═══════════════════════════════════════════════════════════════════════
// LIMITS & HELPERS
// ═══════════════════════════════════════════════════════════════════════
const MAX_BODY_BYTES = 256 * 1024;
const RATE_WINDOW_MS = 60_000;
const RATE_MAX_HITS = 120;
const rateBuckets = new Map();
const suspicionBuckets = new Map();
const SUSPICION_WINDOW_MS = 5 * 60_000;
const SUSPICION_MAX = 3;
function trackSuspicion(tokenHash) {
  const now = Date.now();
  const bucket = suspicionBuckets.get(tokenHash);
  if (!bucket || bucket.resetAt < now) {
    suspicionBuckets.set(tokenHash, {
      count: 1,
      resetAt: now + SUSPICION_WINDOW_MS
    });
    return 1;
  }
  bucket.count++;
  return bucket.count;
}
function clearSuspicion(tokenHash) {
  suspicionBuckets.delete(tokenHash);
}
function rateLimit(key) {
  const now = Date.now();
  const bucket = rateBuckets.get(key);
  if (!bucket || bucket.resetAt < now) {
    rateBuckets.set(key, {
      count: 1,
      resetAt: now + RATE_WINDOW_MS
    });
    if (rateBuckets.size > 10_000) {
      for (const [k, v] of rateBuckets)if (v.resetAt < now) rateBuckets.delete(k);
    }
    return true;
  }
  if (bucket.count >= RATE_MAX_HITS) return false;
  bucket.count++;
  return true;
}
async function sha256Hex(input) {
  const buf = new TextEncoder().encode(input);
  const digest = await crypto.subtle.digest("SHA-256", buf);
  return Array.from(new Uint8Array(digest)).map((b)=>b.toString(16).padStart(2, "0")).join("");
}
async function revokeSession(supabase, tokenHash, reason) {
  try {
    await supabase.from("user_sessions").update({
      revoked_at: new Date().toISOString()
    }).eq("token", tokenHash).is("revoked_at", null);
    console.log(`🚨 SESSION REVOKED: token=${tokenHash.slice(0, 12)}... reason=${reason}`);
  } catch (e) {
    console.error("Failed to revoke session:", e);
  }
}
async function flagSuspicious(supabase, tokenHash, reason, extra = {}) {
  const count = trackSuspicion(tokenHash);
  console.warn(`⚠️ SUSPICIOUS: token=${tokenHash.slice(0, 12)}... reason=${reason} count=${count}`, extra);
  if (count >= SUSPICION_MAX) {
    await revokeSession(supabase, tokenHash, `Too many violations: ${reason}`);
    clearSuspicion(tokenHash);
    return true;
  }
  return false;
}
// 🔒 Recursively strip business_id / businessId from any response payload
function stripBusinessId(obj) {
  if (Array.isArray(obj)) return obj.map(stripBusinessId);
  if (obj && typeof obj === "object") {
    const out = {};
    for (const [k, v] of Object.entries(obj)){
      if (k === "business_id" || k === "businessId") continue;
      out[k] = stripBusinessId(v);
    }
    return out;
  }
  return obj;
}
// ═══════════════════════════════════════════════════════════════════════
// HANDLER
// ═══════════════════════════════════════════════════════════════════════
Deno.serve(async (req)=>{
  const cors = corsFor(req);
  if (cors === null) return new Response(JSON.stringify({
    error: "Origin not allowed"
  }), {
    status: 403,
    headers: {
      "Content-Type": "application/json"
    }
  });
  const json = (body, status = 200)=>new Response(JSON.stringify(body), {
      status,
      headers: {
        ...cors,
        "Content-Type": "application/json"
      }
    });
  if (req.method === "OPTIONS") return new Response(null, {
    headers: cors
  });
  if (req.method !== "POST") return json({
    error: "Method not allowed"
  }, 405);
  try {
    const len = Number(req.headers.get("content-length") ?? 0);
    if (len > MAX_BODY_BYTES) return json({
      error: "Request too large"
    }, 413);
    const raw = await req.text();
    if (raw.length > MAX_BODY_BYTES) return json({
      error: "Request too large"
    }, 413);
    let parsed;
    try {
      parsed = JSON.parse(raw);
    } catch  {
      return json({
        error: "Invalid JSON"
      }, 400);
    }
    const action = parsed.action;
    const params = parsed.params ?? {};
    const sessionToken = typeof parsed.sessionToken === "string" ? parsed.sessionToken : "";
    const clientFingerprint = typeof parsed.deviceFingerprint === "string" ? parsed.deviceFingerprint : "";
    // ── 1. Action name validation ────────────────────────────────────
    if (!action || typeof action !== "string" || action.length > 80 || !/^[a-z0-9_]+$/i.test(action)) {
      return json({
        error: "Invalid action"
      }, 400);
    }
    if (DENY_LIST.has(action)) return json({
      error: "Forbidden"
    }, 403);
    const isAllowed = ALLOWED_SECURE.has(action) || PROXYABLE_NON_SECURE.has(action);
    if (!isAllowed) {
      console.warn("db-rpc: rejected non-allowlisted action", action);
      return json({
        error: "Invalid action"
      }, 400);
    }
    // ── 2. Rate limit ────────────────────────────────────────────────
    const rlKey = sessionToken || (req.headers.get("x-forwarded-for") ?? "anon");
    if (!rateLimit(rlKey)) return json({
      error: "Too many requests"
    }, 429);
    // ── 3. Supabase client ───────────────────────────────────────────
    const supabase = createClient(Deno.env.get("SUPABASE_URL") ?? "", Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "", {
      auth: {
        persistSession: false
      }
    });
    // ── 4. Session & Fingerprint validation ──────────────────────────
    let session = null;
    let tokenHash = null;
    if (!NEEDS_NO_SESSION.has(action)) {
      if (!sessionToken) return json({
        error: "Missing session token"
      }, 401);
      tokenHash = await sha256Hex(sessionToken);
      const { data: sess } = await supabase.from("user_sessions").select("user_id, business_id, revoked_at, expires_at, device_fingerprint").eq("token", tokenHash).maybeSingle();
      if (!sess) {
        console.warn(`db-rpc: invalid session token (unknown hash): ${tokenHash.slice(0, 12)}...`);
        return json({
          error: "Invalid session"
        }, 401);
      }
      if (sess.revoked_at) {
        console.warn(`db-rpc: session already revoked: ${tokenHash.slice(0, 12)}...`);
        return json({
          error: "Session revoked"
        }, 401);
      }
      if (new Date(sess.expires_at) < new Date()) {
        console.warn(`db-rpc: session expired: ${tokenHash.slice(0, 12)}...`);
        await revokeSession(supabase, tokenHash, "expired");
        return json({
          error: "Session expired"
        }, 401);
      }
      // 🚨 STRICT FINGERPRINT CHECK
      if (sess.device_fingerprint) {
        if (!clientFingerprint) {
          const revoked = await flagSuspicious(supabase, tokenHash, "missing_fingerprint", {
            user: sess.user_id
          });
          return json({
            error: "Missing device fingerprint",
            revoked
          }, 401);
        }
        if (sess.device_fingerprint !== clientFingerprint) {
          await revokeSession(supabase, tokenHash, "fingerprint_mismatch");
          await supabase.from("business_events").insert({
            business_id: sess.business_id,
            event_type: "security.session_revoked",
            payload: {
              reason: "fingerprint_mismatch",
              user_id: sess.user_id,
              expected_fp: sess.device_fingerprint?.slice(0, 8),
              got_fp: clientFingerprint?.slice(0, 8),
              action,
              at: new Date().toISOString()
            }
          }).catch(()=>{});
          return json({
            error: "Session used from a different device — session revoked for security"
          }, 401);
        }
      }
      // Verify user & business still match
      const { data: userRow } = await supabase.from("users").select("role, business_id, username").eq("id", sess.user_id).maybeSingle();
      if (!userRow || userRow.business_id !== sess.business_id) {
        await revokeSession(supabase, tokenHash, "user_business_mismatch");
        return json({
          error: "Session invalid"
        }, 401);
      }
      clearSuspicion(tokenHash);
      session = {
        user_id: sess.user_id,
        business_id: sess.business_id,
        token: tokenHash,
        role: userRow.role,
        username: userRow.username
      };
    }
    // ── 5. Role gate ─────────────────────────────────────────────────
    // ── 5. Role gate (case-insensitive) ──────────────────────────────
    const allowedRoles = ROLE_GATES[action];
    if (allowedRoles) {
      if (!session) return json({
        error: "Unauthorized"
      }, 401);
      const callerRole = String(session.role ?? "").trim().toLowerCase();
      const normalizedAllowedRoles = allowedRoles.map((r)=>r.trim().toLowerCase());
      if (!normalizedAllowedRoles.includes(callerRole)) {
        if (tokenHash) {
          await flagSuspicious(supabase, tokenHash, `role_violation:${callerRole}->${action}`);
        }
        return json({
          error: "Forbidden"
        }, 403);
      }
    }
    // ── 6. Force trusted params & sanitize ───────────────────────────
    const safeParams = params && typeof params === "object" && !Array.isArray(params) ? {
      ...params
    } : {};
    if (action === "update_business_info_secure") {
      delete safeParams.p_id;
    }
    if (session) {
      // 6a. Reject client-sent p_business_id if flag is on (tampered client)
      if (REJECT_CLIENT_BUSINESS_ID && "p_business_id" in safeParams) {
        console.warn("db-rpc: client sent p_business_id — rejecting", {
          action,
          user: session.user_id,
          token: session.token.slice(0, 12)
        });
        const revoked = await flagSuspicious(supabase, session.token, "client_sent_business_id", {
          action
        });
        return json({
          error: "Forbidden: business_id is server-managed",
          revoked
        }, 403);
      }
      // 6b. ALWAYS inject forced params (not just when present)
      const forcedNames = RPC_FORCED_PARAMS[action] ?? DEFAULT_FORCED;
      for (const paramName of forcedNames){
        const sessionField = FORCE_FROM_SESSION[paramName];
        if (sessionField) {
          safeParams[paramName] = session[sessionField];
        }
      }
      // 6c. Force JSONB record fields
      const FORCED_RECORD_FIELDS = {
        business_id: session.business_id,
        user_id: session.user_id,
        username: session.username
      };
      for (const rk of [
        "p_record",
        "p_data",
        "p_payload"
      ]){
        const rec = safeParams[rk];
        if (rec && typeof rec === "object" && !Array.isArray(rec)) {
          const clone = {
            ...rec
          };
          for (const [field, value] of Object.entries(FORCED_RECORD_FIELDS)){
            if (field in clone) clone[field] = value;
          }
          safeParams[rk] = clone;
        }
      }
    }
    // ── 7. Verify Password for destructive actions ───────────────────
    if (action === "delete_user_secure") {
      const adminUsername = safeParams.p_admin_username;
      const adminPassword = safeParams.p_admin_password;
      if (!adminUsername || !adminPassword) {
        return json({
          error: "Password required for this action"
        }, 400);
      }
      const { data: adminUser, error: adminErr } = await supabase.from("users").select("password").eq("username", adminUsername).eq("business_id", session?.business_id).maybeSingle();
      if (adminErr || !adminUser) {
        return json({
          error: "Admin account not found"
        }, 404);
      }
      const isValid = await bcrypt.compare(adminPassword, adminUser.password);
      if (!isValid) {
        if (tokenHash) {
          const revoked = await flagSuspicious(supabase, tokenHash, "invalid_admin_password", {
            action
          });
          return json({
            error: "invalid_password",
            revoked
          }, 401);
        }
        return json({
          error: "invalid_password"
        }, 401);
      }
      delete safeParams.p_admin_password;
      delete safeParams.p_admin_username;
    }
    // ── 8. Call the RPC ──────────────────────────────────────────────
    const { data, error } = await supabase.rpc(action, safeParams);
    if (error) {
      console.error("db-rpc: RPC error", {
        action,
        code: error.code,
        msg: error.message,
        user: session?.user_id ?? "anon",
        biz_session: session?.business_id ?? "n/a",
        biz_injected: safeParams.p_business_id ?? "n/a"
      });
      if (error.code === "P0001") {
        return json({
          error: error.message,
          code: error.code
        }, 400);
      }
      const SAFE_CODES = {
        "23514": "Check failed",
        "23505": "Already exists",
        "23503": "Referenced row missing",
        "P0002": "Not found",
        "22P02": "Invalid input format"
      };
      return json({
        error: SAFE_CODES[error.code ?? ""] ?? "Request failed",
        code: error.code
      }, 500);
    }
    // ── 9. Scrub business_id from response ───────────────────────────
    return json({
      success: true,
      data: stripBusinessId(data)
    });
  } catch (e) {
    console.error("db-rpc crash:", e);
    return json({
      error: "Internal error"
    }, 500);
  }
});
