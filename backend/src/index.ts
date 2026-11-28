import {
  clientIP,
  isValidDeviceToken,
  json,
  rateLimitKV,
  readJsonBody,
  registrationAuthorized,
  sanitizeSupplements,
  text,
  withSecurityHeaders,
} from "./http";
import { matchSupplements, type FDARecord, type Supplement } from "./matcher";

export interface Env {
  DEVICE_TOKENS: KVNamespace;
  APNS_KEY_ID?: string;
  APNS_TEAM_ID?: string;
  OPENFDA_API_KEY?: string;
  REGISTRATION_SECRET?: string;
}

type RegisterBody = {
  deviceToken: string;
  supplements: Supplement[];
};

const OPEN_FDA_BASE = "https://api.fda.gov";

async function fetchRecentFDA(env: Env): Promise<FDARecord[]> {
  const endpoints = ["food/enforcement", "drug/enforcement"];
  const records: FDARecord[] = [];

  for (const endpoint of endpoints) {
    const url = new URL(`${OPEN_FDA_BASE}/${endpoint}.json`);
    url.searchParams.set("limit", "100");
    if (env.OPENFDA_API_KEY) {
      url.searchParams.set("api_key", env.OPENFDA_API_KEY);
    }
    const res = await fetch(url.toString());
    if (!res.ok) continue;
    const json = (await res.json()) as { results?: Array<Record<string, string>> };
    for (const row of json.results ?? []) {
      const id = [row.recall_number, row.product_description, row.report_date].join("|");
      records.push({
        id,
        productDescription: row.product_description,
        recallingFirm: row.recalling_firm,
        reasonForRecall: row.reason_for_recall,
      });
    }
  }
  return records;
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    if (request.method === "POST" && url.pathname === "/v1/register") {
      if (!registrationAuthorized(request, env.REGISTRATION_SECRET)) {
        return text("Unauthorized", 401);
      }
      const ip = clientIP(request);
      if (!(await rateLimitKV(env.DEVICE_TOKENS, `register:${ip}`))) {
        return text("Too many requests", 429);
      }
      const parsed = await readJsonBody(request);
      if (!parsed.ok) return parsed.response;
      const body = parsed.value as RegisterBody;
      if (!isValidDeviceToken(body.deviceToken)) {
        return text("Invalid device token", 400);
      }
      const supplements = sanitizeSupplements(body.supplements);
      if (supplements == null) {
        return text("Invalid supplements payload", 400);
      }
      const normalized: Supplement[] = supplements.map((s, index) => ({
        id: s.id ?? `client-${index}`,
        brand: s.brand ?? "",
        productName: s.productName ?? "",
      }));
      await env.DEVICE_TOKENS.put(body.deviceToken, JSON.stringify(normalized));
      return json({ ok: true });
    }

    if (request.method === "POST" && url.pathname === "/v1/check") {
      const ip = clientIP(request);
      if (!(await rateLimitKV(env.DEVICE_TOKENS, `check:${ip}`))) {
        return text("Too many requests", 429);
      }
      const parsed = await readJsonBody(request);
      if (!parsed.ok) return parsed.response;
      const body = parsed.value as { supplements?: unknown };
      const supplements = sanitizeSupplements(body.supplements);
      if (supplements == null) {
        return text("Invalid supplements payload", 400);
      }
      const normalized: Supplement[] = supplements.map((s, index) => ({
        id: s.id ?? `client-${index}`,
        brand: s.brand ?? "",
        productName: s.productName ?? "",
      }));
      const records = await fetchRecentFDA(env);
      const matches = matchSupplements(normalized, records);
      return json({ matches, disclaimer: "Confirm with FDA and manufacturer." });
    }

    return withSecurityHeaders(new Response("Supplement Watch Worker", { status: 200 }));
  },

  async scheduled(_event: ScheduledEvent, env: Env, _ctx: ExecutionContext): Promise<void> {
    const list = await env.DEVICE_TOKENS.list();
    const records = await fetchRecentFDA(env);

    for (const key of list.keys) {
      const raw = await env.DEVICE_TOKENS.get(key.name);
      if (!raw) continue;
      const supplements = JSON.parse(raw) as Supplement[];
      const matches = matchSupplements(supplements, records);
      if (matches.length === 0) continue;
      // Pro push: wire APNs with APNS_KEY_ID / APNS_TEAM_ID secrets in production.
      console.log(JSON.stringify({ matchCount: matches.length }));
    }
  },
};