import { matchSupplements, type FDARecord, type Supplement } from "./matcher";

export interface Env {
  DEVICE_TOKENS: KVNamespace;
  APNS_KEY_ID?: string;
  APNS_TEAM_ID?: string;
  OPENFDA_API_KEY?: string;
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
      const body = (await request.json()) as RegisterBody;
      if (!body.deviceToken || !Array.isArray(body.supplements)) {
        return new Response("Invalid payload", { status: 400 });
      }
      await env.DEVICE_TOKENS.put(body.deviceToken, JSON.stringify(body.supplements));
      return Response.json({ ok: true });
    }

    if (request.method === "POST" && url.pathname === "/v1/check") {
      const body = (await request.json()) as { supplements: Supplement[] };
      const records = await fetchRecentFDA(env);
      const matches = matchSupplements(body.supplements ?? [], records);
      return Response.json({ matches, disclaimer: "Confirm with FDA and manufacturer." });
    }

    return new Response("Supplement Watch Worker", { status: 200 });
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
      console.log(JSON.stringify({ device: key.name, matchCount: matches.length }));
    }
  },
};