# Supplement Watch

iOS app (US-only) that lets people save vitamins and supplements on a **shelf**, then checks recent **FDA enforcement / recall** data from [openFDA](https://open.fda.gov/) for possible mentions of saved brands or products. Matches show **confidence**, **reason text**, and a prominent reminder to **confirm with FDA and the manufacturer**.

**Not medical advice.** Supplement Watch does not guarantee safety or completeness of FDA data.

**Privacy policy:** [PRIVACY.md](PRIVACY.md) (also linked in-app and on the paywall). Update `AppLegalConfig.privacyPolicyURL` if you host the policy on a custom domain.

## Repository layout

| Path | Purpose |
|------|---------|
| `ios/` | SwiftUI app (`com.supplementwatch.app`), iOS 17+ |
| `SupplementWatchCore/` | Shared Swift package: openFDA client, shelf store, matcher, check service |
| `backend/` | Optional Cloudflare Worker (cron + device registration for Pro push) |

## Core loop

1. **Add** — manual brand + product name, or optional barcode (Open Food Facts).
2. **Shelf** — free tier capped at **10** items; **Pro** unlimited.
3. **Check** — pulls recent enforcement records and runs the matcher.
4. **Alerts** — list matches with confidence + reasons; detail screen repeats the FDA confirmation disclaimer.
5. **Pro** — StoreKit 2 (`supplementwatch.pro.monthly`, `supplementwatch.pro.yearly`), ~24h automatic FDA checks, `BGAppRefreshTask`, and `POST /v1/register` to your Worker for push (APNs wiring in Worker is still TODO).

## openFDA (free tier)

Base URL: `https://api.fda.gov`

Supplement Watch uses these **enforcement** endpoints (dietary supplements may appear under food and/or drug enforcement listings depending on how FDA filed the event):

| Endpoint | JSON | Notes |
|----------|------|--------|
| Food enforcement | [`/food/enforcement.json`](https://api.fda.gov/food/enforcement.json) | Primary source for many food/supplement recalls |
| Drug enforcement | [`/drug/enforcement.json`](https://api.fda.gov/drug/enforcement.json) | Some supplement-related enforcement appears here |

**Common query parameters** (see [openFDA query syntax](https://open.fda.gov/apis/query-syntax/)):

- `limit` — page size (max 1000)
- `search` — e.g. `report_date:[20250101+TO+99991231]` for date windowing
- `api_key` — optional; increases rate limits on the free tier

The iOS app uses `OpenFDAClient` in `SupplementWatchCore` with a default **90-day** `report_date` filter and **100** records per endpoint per check.

**You should always verify** matches on [FDA recalls & alerts](https://www.fda.gov/safety/recalls-market-withdrawals-safety-alerts) and with the product manufacturer.

## Open Food Facts (optional barcode)

When the user scans a barcode, the app calls:

`GET https://world.openfoodfacts.org/api/v2/product/{barcode}.json`

Prefill is best-effort; many supplements are missing or incomplete in OFF.

## Architecture

- **Watchlist** — `ShelfStore` (persisted `UserDefaults`)
- **Matcher** — `SupplementMatcher` (token overlap + brand/product phrase hits)
- **Cron** — optional Worker `scheduled` handler + `/v1/register` for Pro device tokens

## Build & test

### Core package tests (matcher + shelf)

```bash
cd SupplementWatchCore
swift test
```

### iOS app

Requires Xcode 15+ and iOS 17 SDK.

**Option A — generated project** (included):

```bash
cd ios
python3 generate_xcodeproj.py   # re-run after adding/removing Swift files
open SupplementWatch.xcodeproj
```

Set your **Development Team** in the SupplementWatch target, then build for a simulator or device. Attach `SupplementWatch/Resources/StoreKit.storekit` in the scheme for local subscription testing.

**Option B — XcodeGen** (if installed): `xcodegen generate` using `ios/project.yml`.

**Option C — Manual Xcode project**

1. File → New → iOS App (SwiftUI), bundle ID `com.supplementwatch.app`.
2. Add local package: `../SupplementWatchCore`.
3. Add all files under `ios/SupplementWatch/`.
4. Enable **Camera** usage (barcode) — key `NSCameraUsageDescription` is set in `project.yml` for XcodeGen.

### StoreKit 2

Create subscription products in App Store Connect:

- `supplementwatch.pro.monthly`
- `supplementwatch.pro.yearly`

Use a **StoreKit Configuration** file in Xcode for local testing.

### Backend (optional)

```bash
cd backend
npm install
npm test
npx wrangler dev
```

Configure `DEVICE_TOKENS` KV in `wrangler.toml`, deploy, then set **Release** build keys in Xcode (`WorkerBaseURL`, optional `WorkerRegistrationSecret` matching `wrangler secret put REGISTRATION_SECRET`). Debug builds can override the URL under **Settings → Developer**.

Worker `/v1/register` and `/v1/check` enforce JSON size limits, payload validation, per-IP rate limits (KV), security headers, and optional Bearer registration auth.

Matcher defaults are stricter (medium ≥ 0.38, high ≥ 0.62) and require a brand hit, product hit, or ≥35% token overlap before surfacing a match.

## Screens

Onboarding · Add/Scan · Shelf · Alerts · Detail · Paywall · Settings

## License

Prototype / product scaffold — add your license before distribution.