import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

type ArticleRecord = {
  id?: number | string;
  title?: string | null;
  summary?: string | null;
  body?: string | null;
  status?: string | null;
};

type WebhookPayload = {
  type?: string;
  table?: string;
  schema?: string;
  record?: ArticleRecord | null;
  old_record?: ArticleRecord | null;
};

type FirebaseServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
};

const json = (body: unknown, status = 200): Response =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });

function constantTimeEqual(left: string, right: string): boolean {
  if (left.length !== right.length) return false;
  let mismatch = 0;
  for (let index = 0; index < left.length; index++) {
    mismatch |= left.charCodeAt(index) ^ right.charCodeAt(index);
  }
  return mismatch === 0;
}

function base64Url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
}

function encodeJson(value: unknown): string {
  return base64Url(new TextEncoder().encode(JSON.stringify(value)));
}

async function getFirebaseAccessToken(
  account: FirebaseServiceAccount,
): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const unsigned = [
    encodeJson({ alg: "RS256", typ: "JWT" }),
    encodeJson({
      iss: account.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: "https://oauth2.googleapis.com/token",
      iat: now,
      exp: now + 3600,
    }),
  ].join(".");

  const pem = account.private_key
    .replace(/\\n/g, "\n")
    .replace("-----BEGIN PRIVATE KEY-----", "")
    .replace("-----END PRIVATE KEY-----", "")
    .replace(/\s/g, "");
  const keyBytes = Uint8Array.from(atob(pem), (character) =>
    character.charCodeAt(0)
  );
  const privateKey = await crypto.subtle.importKey(
    "pkcs8",
    keyBytes,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = new Uint8Array(
    await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      privateKey,
      new TextEncoder().encode(unsigned),
    ),
  );
  const assertion = unsigned + "." + base64Url(signature);

  const tokenResponse = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!tokenResponse.ok) {
    throw new Error("Google OAuth token request failed: " + tokenResponse.status);
  }
  const tokenBody = await tokenResponse.json();
  if (typeof tokenBody.access_token !== "string") {
    throw new Error("Google OAuth response did not contain an access token.");
  }
  return tokenBody.access_token as string;
}

Deno.serve(async (request: Request) => {
  if (request.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const webhookSecret = Deno.env.get("NAVA_PUSH_WEBHOOK_SECRET") ?? "";
  const suppliedSecret = request.headers.get("x-nava-webhook-secret") ?? "";
  if (!webhookSecret || !constantTimeEqual(suppliedSecret, webhookSecret)) {
    return json({ error: "Unauthorized webhook" }, 401);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const legacyServiceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  let serviceRoleKey = legacyServiceRoleKey;
  if (!serviceRoleKey) {
    try {
      const secretKeys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}");
      serviceRoleKey = typeof secretKeys.default === "string" ? secretKeys.default : "";
    } catch {
      serviceRoleKey = "";
    }
  }
  const serviceAccountRaw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON") ?? "";
  if (!supabaseUrl || !serviceRoleKey || !serviceAccountRaw) {
    return json({ error: "Required server secrets are not configured" }, 503);
  }

  let payload: WebhookPayload;
  try {
    payload = await request.json();
  } catch {
    return json({ error: "Invalid JSON payload" }, 400);
  }

  if (payload.schema !== "public" || payload.table !== "articles") {
    return json({ skipped: "not an articles event" });
  }

  const eventType = (payload.type ?? "").toUpperCase();
  const record = payload.record;
  if (!record || record.status !== "published") {
    return json({ skipped: "article is not published" });
  }
  if (eventType === "UPDATE" && payload.old_record?.status === "published") {
    return json({ skipped: "article was already published" });
  }
  if (eventType !== "INSERT" && eventType !== "UPDATE") {
    return json({ skipped: "unsupported event type" });
  }

  const articleId = Number(record.id);
  if (!Number.isSafeInteger(articleId) || articleId <= 0) {
    return json({ error: "Invalid article ID" }, 400);
  }

  let serviceAccount: FirebaseServiceAccount;
  try {
    serviceAccount = JSON.parse(serviceAccountRaw) as FirebaseServiceAccount;
  } catch {
    return json({ error: "Firebase service-account JSON is invalid" }, 503);
  }
  if (!serviceAccount.project_id || !serviceAccount.client_email ||
      !serviceAccount.private_key) {
    return json({ error: "Firebase service-account fields are incomplete" }, 503);
  }

  const supabase = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const claim = await supabase.rpc("claim_nava_news_push", {
    p_article_id: articleId,
  });
  if (claim.error) {
    return json({ error: "Could not claim article notification" }, 500);
  }
  if (claim.data !== true) {
    return json({ skipped: "already sent or currently processing" });
  }

  try {
    const accessToken = await getFirebaseAccessToken(serviceAccount);
    const title = (record.title ?? "NAVA").trim().slice(0, 120) || "NAVA";
    const rawBody = (record.summary ?? record.body ?? "نوی خبر خپور شو").trim();
    const body = rawBody.slice(0, 180) || "نوی خبر خپور شو";

    const firebaseResponse = await fetch(
      `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(serviceAccount.project_id)}/messages:send`,
      {
        method: "POST",
        headers: {
          authorization: `Bearer ${accessToken}`,
          "content-type": "application/json",
        },
        body: JSON.stringify({
          message: {
            topic: "nava_news",
            notification: { title, body },
            data: { article_id: String(articleId) },
            android: { priority: "high" },
            apns: {
              headers: { "apns-priority": "10" },
              payload: { aps: { sound: "default" } },
            },
          },
        }),
      },
    );

    if (!firebaseResponse.ok) {
      throw new Error("Firebase Messaging request failed: " + firebaseResponse.status);
    }

    const { error: updateError } = await supabase
      .from("push_notification_log")
      .update({
        status: "sent",
        sent_at: new Date().toISOString(),
        last_error: null,
        updated_at: new Date().toISOString(),
      })
      .eq("article_id", articleId);
    if (updateError) {
      // FCM accepted the message; do not re-send it because the log write failed.
      return json({ sent: true, logWarning: true });
    }
    return json({ sent: true, article_id: articleId });
  } catch (error) {
    const safeError = error instanceof Error ? error.message.slice(0, 240) : "Unknown push error";
    await supabase
      .from("push_notification_log")
      .update({
        status: "failed",
        last_error: safeError,
        updated_at: new Date().toISOString(),
      })
      .eq("article_id", articleId);
    return json({ error: "Push delivery failed", details: safeError }, 502);
  }
});
