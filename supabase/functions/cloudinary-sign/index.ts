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
async function sha1Hex(input) {
  const buf = new TextEncoder().encode(input);
  const digest = await crypto.subtle.digest('SHA-1', buf);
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
    // 1. Parse FormData (because we are sending a file)
    const formData = await req.formData();
    const sessionToken = formData.get('sessionToken');
    const deviceFingerprint = formData.get('deviceFingerprint');
    const file = formData.get('file');
    const folderIntent = formData.get('folder') || 'uploads';
    if (!sessionToken || !file) {
      return json({
        error: 'Session token and file required'
      }, 400);
    }
    const supabase = createClient(Deno.env.get('SUPABASE_URL') ?? '', Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '', {
      auth: {
        persistSession: false
      }
    });
    // 2. Verify Session & Fingerprint
    const tokenHash = await sha256Hex(sessionToken);
    const { data: session, error: sessionErr } = await supabase.from('user_sessions').select('user_id, business_id, device_fingerprint, revoked_at, expires_at').eq('token', tokenHash).maybeSingle();
    if (sessionErr || !session) return json({
      error: 'Invalid session'
    }, 401);
    if (session.revoked_at) return json({
      error: 'Session revoked'
    }, 401);
    if (new Date(session.expires_at) < new Date()) return json({
      error: 'Session expired'
    }, 401);
    // 🚨 Fingerprint Check
    if (session.device_fingerprint && session.device_fingerprint !== deviceFingerprint) {
      return json({
        error: 'Session used from a different device'
      }, 401);
    }
    // 3. Prepare Folder
    const safeIntent = /^[a-z_]{1,32}$/.test(folderIntent) ? folderIntent : 'uploads';
    const safeFolder = `businesses/${session.business_id}/${safeIntent}`;
    // 4. Cloudinary Config
    const apiSecret = Deno.env.get('CLOUDINARY_API_SECRET') ?? '';
    const apiKey = Deno.env.get('CLOUDINARY_API_KEY') ?? '';
    const cloudName = Deno.env.get('CLOUDINARY_CLOUD_NAME') ?? '';
    if (!apiSecret || !apiKey || !cloudName) {
      return json({
        error: 'Cloudinary not configured'
      }, 500);
    }
    // 5. Generate Signature
    const timestamp = Math.floor(Date.now() / 1000);
    const preset = 'stockapp_logos';
    const toSign = `folder=${safeFolder}&timestamp=${timestamp}&upload_preset=${preset}${apiSecret}`;
    const signature = await sha1Hex(toSign);
    // 6. Forward the file to Cloudinary from the SERVER
    const uploadData = new FormData();
    uploadData.append('file', file);
    uploadData.append('api_key', apiKey);
    uploadData.append('timestamp', timestamp.toString());
    uploadData.append('signature', signature);
    uploadData.append('folder', safeFolder);
    uploadData.append('upload_preset', preset);
    const cloudinaryRes = await fetch(`https://api.cloudinary.com/v1_1/${cloudName}/image/upload`, {
      method: 'POST',
      body: uploadData
    });
    if (!cloudinaryRes.ok) {
      const err = await cloudinaryRes.json().catch(()=>({}));
      console.error('Cloudinary upload failed:', err);
      return json({
        error: err.error?.message || 'Upload failed'
      }, 500);
    }
    const result = await cloudinaryRes.json();
    // 7. Return ONLY the URL (No API keys or signatures!)
    return json({
      success: true,
      url: result.secure_url,
      publicId: result.public_id,
      width: result.width,
      height: result.height,
      format: result.format,
      bytes: result.bytes
    });
  } catch (err) {
    console.error('cloudinary-upload crash:', err);
    return json({
      error: 'Internal server error'
    }, 500);
  }
});
