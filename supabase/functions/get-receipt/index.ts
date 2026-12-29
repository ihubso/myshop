import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const ALLOWED_ORIGINS = new Set([
  "https://invent.suctech.store",
  "https://stocksalesapp.store",
  "http://localhost:5500"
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
const rateBuckets = new Map();
function rateLimit(ip, maxPerMinute = 20) {
  const now = Date.now();
  const bucket = rateBuckets.get(ip);
  if (!bucket || bucket.resetAt < now) {
    rateBuckets.set(ip, {
      count: 1,
      resetAt: now + 60_000
    });
    return true;
  }
  if (bucket.count >= maxPerMinute) return false;
  bucket.count++;
  return true;
}
function getSupabaseClient() {
  const supabaseUrl = Deno.env.get("SUPABASE_URL") || "";
  const supabaseKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
  if (!supabaseKey) throw new Error("SUPABASE_SERVICE_ROLE_KEY is missing.");
  return createClient(supabaseUrl, supabaseKey, {
    auth: {
      persistSession: false
    }
  });
}
function mapBusinessInfo(row) {
  if (!row) return null;
  return {
    name: row.name || "",
    address: row.address || "",
    details: row.details || "",
    shopNumber: row.shop_number || row.phone || "",
    phoneNumberTwo: row.phone_number_two || "",
    email: row.email || "",
    Website: row.website || "",
    socialMediaHandles: row.social_media_handles || "",
    logo_url: row.logo_url || "",
    currency: row.currency || "XAF",
    currentLanguage: row.language || "en",
    language: row.language || "en",
    warrantyDuration: Number(row.warranty_duration ?? 0),
    warrantyUnit: row.warranty_unit || "days",
    warrantyText: row.warranty_text || "",
    festiveBadgeEnabled: row.festive_badge_enabled ?? false,
    currentBadgeIndex: row.current_badge_index ?? 0,
    useCustomBadge: row.use_custom_badge ?? false,
    customBadgeText: row.custom_badge_text || "",
    ownerName: row.owner_name || "",
    fontStyle: row.font_style || "default",
    setup_completed: row.setup_completed ?? false
  };
}
function safeJsonParse(s) {
  if (Array.isArray(s)) return s;
  if (typeof s === "string") {
    try {
      const parsed = JSON.parse(s);
      return Array.isArray(parsed) ? parsed : [];
    } catch  {
      return [];
    }
  }
  return [];
}
function normalizeReceipt(raw) {
  if (!raw) return raw;
  // 1. Try to parse the `items` JSONB array (for multi-item receipts)
  let rawItems = safeJsonParse(raw.items);
  if (!Array.isArray(rawItems)) rawItems = [];
  // 🚨 FIX: If `items` is empty but `product_name` exists, it's a single-item sale
  if (rawItems.length === 0 && raw.product_name) {
    rawItems = [
      {
        id: raw.id,
        name: raw.product_name,
        product_name: raw.product_name,
        type: raw.type || "product",
        quantity: raw.quantity || 1,
        price: raw.total_amount || raw.price || 0,
        unitPrice: raw.unit_price || raw.price || 0,
        subtotal: raw.total_amount || raw.price || 0,
        totalPrice: raw.total_amount || raw.price || 0,
        taxRate: raw.tax_rate || 0,
        taxAmount: raw.tax_amount || 0,
        paymentType: raw.payment_type || "Cash",
        customer_name: raw.customer_name || "",
        customer_phone: raw.customer_phone || ""
      }
    ];
  }
  const customerName = raw.customer_name || raw.customerName || raw.customer?.name || rawItems[0]?.customerName || rawItems[0]?.customer_name || "";
  const customerPhone = raw.customer_phone || raw.customerPhone || rawItems[0]?.customer_phone || rawItems[0]?.customerPhone || "";
  const items = rawItems.map((it)=>{
    const name = it.name || it.productName || it.product_name || "Unknown Item";
    const unitPrice = Number(it.unitPrice ?? it.price ?? it.unit_price ?? it.total_amount ?? 0);
    const quantity = Number(it.quantity ?? 1);
    const subtotal = Number(it.subtotal ?? unitPrice * quantity);
    return {
      ...it,
      id: it.id ?? "",
      name,
      productName: name,
      product_name: name,
      type: it.type || "product",
      quantity,
      price: Number(it.price ?? unitPrice),
      unitPrice,
      subtotal,
      totalPrice: Number(it.totalPrice ?? it.total_price ?? subtotal),
      taxRate: Number(it.taxRate ?? it.tax_rate ?? 0),
      taxAmount: Number(it.taxAmount ?? it.tax_amount ?? 0),
      paymentType: it.paymentType || it.payment_type || "Cash",
      mobileMoneyType: it.mobileMoneyType || it.mobile_money_type || "",
      creditRemaining: Number(it.creditRemaining ?? it.credit_remaining ?? 0),
      creditBalance: Number(it.creditBalance ?? it.credit_balance ?? 0),
      amountPaid: Number(it.amountPaid ?? it.amount_paid ?? 0),
      balanceDue: Number(it.balanceDue ?? it.balance_due ?? 0),
      advancePayment: Number(it.advancePayment ?? it.advance_payment ?? 0),
      advancePaymentDate: it.advancePaymentDate ?? it.advance_payment_date ?? null,
      hybridBreakdown: it.hybridBreakdown ?? it.hybrid_breakdown ?? {},
      customerName: it.customerName || it.customer_name || customerName,
      customer_name: it.customer_name || it.customerName || customerName,
      customerPhone: it.customerPhone || it.customer_phone || customerPhone,
      customer_phone: it.customer_phone || it.customerPhone || customerPhone
    };
  });
  return {
    ...raw,
    customerName,
    customer_name: customerName,
    customerPhone,
    customer_phone: customerPhone,
    items
  };
}
serve(async (req)=>{
  const cors = corsFor(req);
  if (cors === null) return new Response(JSON.stringify({
    error: "Origin not allowed"
  }), {
    status: 403
  });
  if (req.method === "OPTIONS") return new Response(null, {
    headers: cors
  });
  const json = (body, status = 200)=>new Response(JSON.stringify(body), {
      status,
      headers: {
        ...cors,
        "Content-Type": "application/json"
      }
    });
  const ip = req.headers.get("x-forwarded-for") || req.headers.get("cf-connecting-ip") || "unknown";
  if (!rateLimit(ip, 20)) {
    return json({
      success: false,
      error: "Too many requests. Please try again later."
    }, 429);
  }
  try {
    const supabase = getSupabaseClient();
    const body = await req.json();
    // 🚨 STRICT MODE: token is now REQUIRED
    const { receiptId, businessId, identifier, token } = body;
    const searchId = receiptId || identifier;
    if (!searchId) return json({
      success: false,
      error: "Missing receiptId"
    }, 400);
    if (!token) return json({
      success: false,
      error: "Missing security token. This receipt cannot be viewed without a valid token."
    }, 401);
    const isUUID = (s)=>/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(s);
    async function searchReceipts(id, bizId, pubToken) {
      // 1. customer_receipts (strict token check)
      let crQuery = supabase.from("customer_receipts").select("*").eq("receipt_id", id).eq("public_token", pubToken);
      if (bizId) crQuery = crQuery.eq("business_id", bizId);
      const { data: crData, error: crError } = await crQuery.maybeSingle();
      if (crData && !crError) return {
        source: "customer_receipts",
        data: crData
      };
      // 2. sales by receipt_id (strict token check)
      let salesQuery = supabase.from("sales").select("*").eq("receipt_id", id).eq("public_token", pubToken);
      if (bizId) salesQuery = salesQuery.eq("business_id", bizId);
      const { data: salesRows, error: salesError } = await salesQuery;
      if (salesRows && salesRows.length > 0 && !salesError) {
        if (salesRows.length > 1) {
          const firstRow = salesRows[0];
          return {
            source: "sales",
            data: {
              ...firstRow,
              items: salesRows.map((row)=>({
                  id: row.id,
                  name: row.product_name || row.productName || "Unknown Item",
                  type: row.type || "product",
                  quantity: row.quantity || 1,
                  price: row.total_amount || row.price || 0,
                  unitPrice: row.unit_price || row.price || 0,
                  subtotal: row.subtotal || row.price || 0,
                  totalPrice: row.total_price || row.total_amount || 0,
                  taxRate: row.tax_rate || 0,
                  taxAmount: row.tax_amount || 0,
                  paymentType: row.payment_type || "Cash",
                  customer_name: row.customer_name || ""
                })),
              _is_aggregated: true
            }
          };
        }
        return {
          source: "sales",
          data: salesRows[0]
        };
      }
      // 3. sales by UUID (strict token)
      if (isUUID(id)) {
        const { data: saleById } = await supabase.from("sales").select("*").eq("id", id).eq("public_token", pubToken).maybeSingle();
        if (saleById) return {
          source: "sales",
          data: saleById
        };
      }
      // 4. customer_receipts by UUID (strict token)
      if (isUUID(id)) {
        const { data: crById } = await supabase.from("customer_receipts").select("*").eq("id", id).eq("public_token", pubToken).maybeSingle();
        if (crById) return {
          source: "customer_receipts",
          data: crById
        };
      }
      // 5. credit_sales (strict token)
      const { data: cData1 } = await supabase.from("credit_sales").select("*").eq("id", id).eq("public_token", pubToken).eq("business_id", bizId).maybeSingle();
      if (cData1) return {
        source: "credit_sales",
        data: cData1
      };
      const { data: cData2 } = await supabase.from("credit_sales").select("*").eq("related_sale_id", id).eq("public_token", pubToken).eq("business_id", bizId).maybeSingle();
      if (cData2) return {
        source: "credit_sales",
        data: cData2
      };
      return null;
    }
    const result = await searchReceipts(searchId, businessId, token);
    if (!result) {
      return json({
        success: false,
        error: "Receipt not found. The link may have expired or the security token is invalid."
      }, 404);
    }
    const responseData = normalizeReceipt(result.data);
    responseData._source = result.source;
    let businessInfo = null;
    const bizId = result.data.business_id || businessId;
    if (bizId) {
      const { data: bizInfo } = await supabase.from("business_info").select("*").eq("id", bizId).maybeSingle();
      if (bizInfo) businessInfo = mapBusinessInfo(bizInfo);
    }
    return json({
      success: true,
      data: responseData,
      businessInfo,
      source: result.source
    });
  } catch (error) {
    console.error("❌ Error:", error);
    return json({
      success: false,
      error: error.message || "Internal server error"
    }, 500);
  }
});
