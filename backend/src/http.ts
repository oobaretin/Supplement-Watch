const MAX_BODY_BYTES = 65_536;
const MAX_SUPPLEMENTS = 500;
const MAX_FIELD_CHARS = 200;
const RATE_WINDOW_SECONDS = 60;
const RATE_MAX_REQUESTS = 30;

const SECURITY_HEADERS: Record<string, string> = {
  "X-Content-Type-Options": "nosniff",
  "X-Frame-Options": "DENY",
  "Referrer-Policy": "no-referrer",
  "Permissions-Policy": "interest-cohort=()",
};

export function withSecurityHeaders(response: Response): Response {
  const headers = new Headers(response.headers);
  for (const [key, value] of Object.entries(SECURITY_HEADERS)) {
    headers.set(key, value);
  }
  return new Response(response.body, {
    status: response.status,
    statusText: response.statusText,
    headers,
  });
}

export function json(data: unknown, status = 200): Response {
  return withSecurityHeaders(
    new Response(JSON.stringify(data), {
      status,
      headers: { "Content-Type": "application/json; charset=utf-8" },
    }),
  );
}

export function text(body: string, status: number): Response {
  return withSecurityHeaders(new Response(body, { status, headers: { "Content-Type": "text/plain; charset=utf-8" } }));
}

export async function readJsonBody(request: Request): Promise<{ ok: true; value: unknown } | { ok: false; response: Response }> {
  const length = request.headers.get("Content-Length");
  if (length && Number.parseInt(length, 10) > MAX_BODY_BYTES) {
    return { ok: false, response: text("Payload too large", 413) };
  }
  const raw = await request.text();
  if (raw.length > MAX_BODY_BYTES) {
    return { ok: false, response: text("Payload too large", 413) };
  }
  if (!raw.trim()) {
    return { ok: false, response: text("Empty body", 400) };
  }
  try {
    return { ok: true, value: JSON.parse(raw) as unknown };
  } catch {
    return { ok: false, response: text("Invalid JSON", 400) };
  }
}

export type Supplement = { id?: string; brand?: string; productName?: string };

export function sanitizeSupplements(input: unknown): Supplement[] | null {
  if (!Array.isArray(input)) return null;
  if (input.length > MAX_SUPPLEMENTS) return null;
  const out: Supplement[] = [];
  for (const row of input) {
    if (!row || typeof row !== "object") return null;
    const rec = row as Record<string, unknown>;
    const brand = clampString(rec.brand, MAX_FIELD_CHARS);
    const productName = clampString(rec.productName, MAX_FIELD_CHARS);
    const id = rec.id != null ? clampString(rec.id, 64) : undefined;
    if (!brand && !productName) continue;
    out.push({ id, brand, productName });
  }
  return out;
}

function clampString(value: unknown, max: number): string {
  if (typeof value !== "string") return "";
  const trimmed = value.trim();
  if (trimmed.length > max) return trimmed.slice(0, max);
  return trimmed;
}

const DEVICE_TOKEN_RE = /^[a-fA-F0-9]{40,200}$/;

export function isValidDeviceToken(token: unknown): token is string {
  return typeof token === "string" && DEVICE_TOKEN_RE.test(token);
}

export function clientIP(request: Request): string {
  return request.headers.get("CF-Connecting-IP") ?? request.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown";
}

export async function rateLimitKV(
  kv: KVNamespace,
  key: string,
  limit = RATE_MAX_REQUESTS,
  windowSec = RATE_WINDOW_SECONDS,
): Promise<boolean> {
  const now = Math.floor(Date.now() / 1000);
  const bucket = `rl:${key}:${Math.floor(now / windowSec)}`;
  const current = Number.parseInt((await kv.get(bucket)) ?? "0", 10);
  if (current >= limit) return false;
  await kv.put(bucket, String(current + 1), { expirationTtl: windowSec * 2 });
  return true;
}

export function registrationAuthorized(request: Request, secret: string | undefined): boolean {
  if (!secret) return true;
  const auth = request.headers.get("Authorization") ?? "";
  const expected = `Bearer ${secret}`;
  if (auth.length !== expected.length) return false;
  let mismatch = 0;
  for (let i = 0; i < auth.length; i++) {
    mismatch |= auth.charCodeAt(i) ^ expected.charCodeAt(i);
  }
  return mismatch === 0;
}