const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return json({ error: "Method not allowed" }, 405);
  }

  const authorization = request.headers.get("Authorization");
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const publicKey =
    Deno.env.get("SUPABASE_ANON_KEY") ??
    Deno.env.get("SUPABASE_PUBLISHABLE_KEY");

  if (!authorization || !supabaseUrl || !publicKey) {
    return json({ error: "Missing authenticated Supabase request" }, 401);
  }

  // Verify the caller against Supabase Auth; never trust a user ID sent by the app.
  const authResponse = await fetch(new URL("/auth/v1/user", supabaseUrl), {
    method: "GET",
    headers: {
      apikey: publicKey,
      Authorization: authorization,
    },
  });
  if (!authResponse.ok) {
    return json({ error: "Unauthenticated" }, 401);
  }

  const user = await authResponse.json();
  if (typeof user.id !== "string") {
    return json({ error: "Invalid user" }, 401);
  }

  const urls = (Deno.env.get("TURN_URLS") ?? "")
    .split(",")
    .map((value) => value.trim())
    .filter((value) => value.length > 0);
  const sharedSecret = Deno.env.get("TURN_SHARED_SECRET");

  // A STUN-only client may still connect on permissive networks.
  // TURN is required for reliable calling across many NAT/firewall combinations.
  if (urls.length === 0 || !sharedSecret) {
    return json({ iceServers: [], turnConfigured: false });
  }

  const expiry = Math.floor(Date.now() / 1000) + 3600;
  const username = `${expiry}:${user.id}`;
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(sharedSecret),
    { name: "HMAC", hash: "SHA-1" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "HMAC",
    key,
    new TextEncoder().encode(username),
  );
  const credential = btoa(
    String.fromCharCode(...new Uint8Array(signature)),
  );

  return json({
    turnConfigured: true,
    ttlSeconds: 3600,
    iceServers: [{
      urls,
      username,
      credential,
    }],
  });
});
