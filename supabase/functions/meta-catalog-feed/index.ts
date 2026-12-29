
import { createClient } from "npm:@supabase/supabase-js@2";

// ======================================================
// SUCCESS TECHNOLOGY — META (FACEBOOK/INSTAGRAM) CATALOG FEED
// Supabase Edge Function: meta-catalog-feed
// ======================================================

const STORE_URL = "https://www.suctech.store";
const PRODUCT_PATH = "/item/?product=";
const DEFAULT_BRAND = "Success Technology";

const CURRENCY = "XOF";
const COUNTRY = "CI";
const SHIPPING_PRICE = "1500.00";

const PAGE_SIZE = 500;

// Correct format according to Meta docs
const DISABLED_CAPABILITIES = "['c2c_marketplace','marketplace_shops']";

const COLUMNS = [
  "id",
  "title",
  "description",
  "availability",
  "condition",
  "link",
  "image_link",
  "brand",
  "price",
  "google_product_category",
  "fb_product_category",
  "quantity_to_sell_on_facebook",
  "sale_price",
  "sale_price_effective_date",
  "item_group_id",
  "gender",
  "color",
  "size",
  "age_group",
  "material",
  "pattern",
  "shipping",
  "shipping_weight",
  "offer_disclaimer",
  "offer_disclaimer_url",
  "video[0].url",
  "video[0].tag[0]",
  "gtin",
  "style[0]",
  "disabled_capabilities",
] as const;

type Column = (typeof COLUMNS)[number];

// ======================================================
// HELPERS
// ======================================================

function cleanText(value: unknown): string {
  return String(value ?? "")
    .replace(/\u0000/g, "")
    .replace(/[\u0001-\u0008\u000B\u000C\u000E-\u001F]/g, "");
}

function stripHtml(value: string): string {
  return value.replace(/<[^>]*>/g, " ");
}

function normalize(value: unknown): string {
  return stripHtml(cleanText(value))
    .replace(/\r\n|\r|\n/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

function csvCell(value: unknown): string {
  const s = normalize(value);
  if (s === "" || /[",]/.test(s)) {
    return `"${s.replace(/"/g, '""')}"`;
  }
  return s;
}

function validHttpUrl(value: unknown): string {
  const input = normalize(value);
  if (!input) return "";
  try {
    const url = new URL(input);
    if (url.protocol !== "https:" && url.protocol !== "http:") return "";
    return url.href;
  } catch {
    return "";
  }
}

function validPrice(value: unknown): number | null {
  if (value === null || value === undefined || value === "") return null;
  const n = Number(value);
  if (!Number.isFinite(n) || n <= 0) return null;
  return n;
}

function validStock(value: unknown): number {
  const n = Number(value ?? 0);
  return Number.isFinite(n) && n > 0 ? Math.floor(n) : 0;
}

function productUrl(id: string): string {
  return `${STORE_URL}${PRODUCT_PATH}${encodeURIComponent(id)}`;
}

function shippingField(): string {
  return `${COUNTRY}::Standard:${SHIPPING_PRICE} ${CURRENCY}`;
}

function errorResponse(message: string, status: number): Response {
  return new Response(JSON.stringify({ error: message, status }), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store",
      "Access-Control-Allow-Origin": "*",
    },
  });
}

// ======================================================
// EDGE FUNCTION
// ======================================================

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response(null, {
      status: 204,
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "GET, OPTIONS",
        "Access-Control-Allow-Headers": "authorization, apikey, content-type",
      },
    });
  }

  if (req.method !== "GET") {
    return errorResponse("Method not allowed. Use GET.", 405);
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const supabaseKey =
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ??
      Deno.env.get("SUPABASE_SECRET_KEY");

    if (!supabaseUrl || !supabaseKey) {
      throw new Error(
        "Missing Supabase configuration. Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY in Edge Function secrets.",
      );
    }

    const supabase = createClient(supabaseUrl, supabaseKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const products: Record<string, unknown>[] = [];
    let offset = 0;

    while (true) {
      const { data, error } = await supabase
        .from("products")
        .select(
          "id, name, description, price, stock, image, images, brand, category",
        )
        .order("id", { ascending: true })
        .range(offset, offset + PAGE_SIZE - 1);

      if (error) {
        throw new Error(`Could not read products from Supabase: ${error.message}`);
      }

      const batch = (data ?? []) as Record<string, unknown>[];
      products.push(...batch);

      if (batch.length < PAGE_SIZE) break;
      offset += PAGE_SIZE;
      if (products.length >= 50000) break;
    }

    const rows: string[] = [];
    rows.push(COLUMNS.join(","));

    let included = 0;
    let skipped = 0;

    for (const p of products) {
      const id = normalize(p.id).slice(0, 100);
      const title = normalize(p.name).slice(0, 200);
      const description = (normalize(p.description) || title).slice(0, 9999);
      const priceNumber = validPrice(p.price);
      const stock = validStock(p.stock);
      const imageLink = validHttpUrl(p.image);
      const brand = (normalize(p.brand) || DEFAULT_BRAND).slice(0, 100);

      if (!id || !title || priceNumber === null || !imageLink) {
        skipped++;
        continue;
      }

      const availability = stock > 0 ? "in stock" : "out of stock";
      const price = `${priceNumber.toFixed(2)} ${CURRENCY}`;
      const link = productUrl(id);

      const row: Record<Column, string> = {
        id: csvCell(id),
        title: csvCell(title),
        description: csvCell(description),
        availability: csvCell(availability),
        condition: csvCell("new"),
        link: csvCell(link),
        image_link: csvCell(imageLink),
        brand: csvCell(brand),
        price: csvCell(price),
        google_product_category: "",
        fb_product_category: "",
        quantity_to_sell_on_facebook: csvCell(stock > 0 ? stock : ""),
        sale_price: "",
        sale_price_effective_date: "",
        item_group_id: "",
        gender: "",
        color: "",
        size: "",
        age_group: "",
        material: "",
        pattern: "",
        shipping: csvCell(shippingField()),
        shipping_weight: "",
        offer_disclaimer: "",
        offer_disclaimer_url: "",
        "video[0].url": "",
        "video[0].tag[0]": "",
        gtin: "",
        "style[0]": "",
        disabled_capabilities: csvCell(DISABLED_CAPABILITIES),
      };

      rows.push(COLUMNS.map((c) => row[c] ?? "").join(","));
      included++;
    }

    const csv = "\uFEFF" + rows.join("\r\n") + "\r\n";

    return new Response(csv, {
      status: 200,
      headers: {
        "Content-Type": "text/csv; charset=utf-8",
        "Content-Disposition": 'inline; filename="meta-catalog.csv"',
        "Cache-Control": "public, max-age=300",
        "Access-Control-Allow-Origin": "*",
        "X-Products-Fetched": String(products.length),
        "X-Products-Included": String(included),
        "X-Products-Skipped": String(skipped),
      },
    });
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    return errorResponse(message, 500);
  }
});