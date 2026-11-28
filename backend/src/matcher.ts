/** Mirrors SupplementWatchCore matcher scoring for Worker-side cron checks. */

export type FDARecord = {
  id: string;
  productDescription?: string;
  recallingFirm?: string;
  reasonForRecall?: string;
};

export type Supplement = {
  id: string;
  brand: string;
  productName: string;
};

export type MatchResult = {
  supplementId: string;
  recordId: string;
  score: number;
  confidence: "low" | "medium" | "high";
  reason: string;
};

const HIGH = 0.62;
const MEDIUM = 0.38;

function tokens(text: string): Set<string> {
  return new Set(
    text
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, " ")
      .split(/\s+/)
      .filter((t) => t.length >= 2)
  );
}

function jaccard(a: Set<string>, b: Set<string>): number {
  if (a.size === 0 || b.size === 0) return 0;
  let inter = 0;
  for (const t of a) if (b.has(t)) inter++;
  return inter / (a.size + b.size - inter);
}

function containsWholeToken(needle: string, haystack: string): boolean {
  const n = needle.trim().toLowerCase();
  if (n.length < 2) return false;
  const re = new RegExp(`\\b${n.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}\\b`, "i");
  return re.test(haystack);
}

export function matchSupplements(
  supplements: Supplement[],
  records: FDARecord[]
): MatchResult[] {
  const out: MatchResult[] = [];
  for (const supplement of supplements) {
    for (const record of records) {
      const searchable = [record.productDescription, record.recallingFirm, record.reasonForRecall]
        .filter(Boolean)
        .join(" ");
      if (!searchable) continue;

      const brand = supplement.brand.trim();
      const product = supplement.productName.trim();
      const itemTokens = tokens(`${brand} ${product}`);
      const recordTokens = tokens(searchable);
      const overlap = jaccard(itemTokens, recordTokens);
      let score = overlap;
      const reasons: string[] = [];

      const brandMatched = brand.length > 0 && containsWholeToken(brand, searchable);
      const productTokens = tokens(product);
      const productOverlap = jaccard(productTokens, recordTokens);
      const productMatched =
        product.length > 0 &&
        (containsWholeToken(product, searchable) || productOverlap >= 0.35);

      if (brandMatched) {
        score += 0.35;
        reasons.push(`Brand "${brand}" appears in the FDA record.`);
      }
      if (product.length > 0 && containsWholeToken(product, searchable)) {
        score += 0.25;
        reasons.push(`Product name "${product}" appears in the FDA description.`);
      } else if (productOverlap >= 0.25) {
        score += 0.15;
      }

      score = Math.min(score, 1);
      if (!brandMatched && !productMatched && overlap < 0.35) continue;
      if (score < MEDIUM) continue;

      const confidence = score >= HIGH ? "high" : "medium";
      out.push({
        supplementId: supplement.id,
        recordId: record.id,
        score,
        confidence,
        reason: reasons.join(" ") || "Partial text similarity.",
      });
    }
  }
  return out.sort((a, b) => b.score - a.score);
}