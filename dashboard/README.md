# Feather dashboard

A separate web dashboard linked to the full assist script. The game remains headless. The publisher reads the existing cache and reports identity, honey, hive, amulets, actual gear, progression/gear queues, crafting needs, nectar, planters and inventory. It never receives game commands, refreshes server stats, modifies a bee, or spends an item.

## Run locally

Requires Node 22.12+ (tested with Node 24).

```sh
cd dashboard
npm install
cp .env.example .env.local
npm run dev
```

Open http://127.0.0.1:5173. `/demo` works without backend configuration and is explicitly read-only. The demo includes three snapshots and one empty account; it contains no fabricated history. Game icons are individual supplied reference assets; the reference application's source and branding are not shipped.

## Secret-key access

The latest human request replaces Discord/email login. Click **Generate a new secret key**, copy it, then open the dashboard. The same master key opens your workspace and authorizes your assist publisher. It is displayed once, never stored in browser localStorage, never placed in a URL and cannot be recovered. Supabase stores only SHA-256 hashes. Standard Supabase session tokens persist in the browser after key authentication. A private service-only owner-key table authorizes generation of a single-use session token; no email is sent. Additional keys created in Settings ingest only and cannot open the dashboard. Revoking an ingestion key stops its publishing access; it does not delete the master workspace identity. Keep the master key like a password.

On this machine the already-provisioned workspace key is in the ignored `.workspace-private.json` file. It is intentionally absent from Git and this README. `.session-private.json` is also local-only. Do not share these files. `tools/provision-workspace.mjs` opens an existing saved workspace or creates one only when the private file is absent; it never prints credentials.

## Link the full assist

The repository's `start.luau` loads the full assist. Do not replace it with this dashboard. Before the normal loader, set:

```lua
getgenv().FullHiveDashboard = {
    Endpoint = "https://YOUR_PROJECT.supabase.co/functions/v1/ingest",
    Key = "YOUR_PERSONAL_KEY",
    Interval = 30
}
-- Execute the usual full assist loader next.
```

Alternatively save the same JSON configuration privately in the executor as `Feather-dashboard-USERID.json` (capitalized Endpoint/Key/Interval). The runtime reads that account-specific file if no explicit configuration exists. Never put a secret in a public loader, committed config, or chat message. `Enabled=false` disables publishing. Endpoint must be HTTPS and match `/functions/v1/ingest`; the interval is clamped to 15–300 seconds. The report exposes only status/count/time/HTTP status, not keys, URLs, full request bodies, or raw transport errors.

A single asynchronous request can be in flight. Every scheduled heartbeat uses a new cache projection; there are no catch-up floods, spending replays, automatic rejoins, extra UI, or server-stat reads. Stopping the runtime invalidates the publisher owner; late responses cannot alter a replacement report. The configured key applies only to its workspace. `getgenv().FullHiveDashboardExport()` also returns a read-only snapshot for manual export/import. Missing game fields are omitted and displayed as unknown. No hive-power formula, badge count, sticker data, planter countdown, or historical honey is invented. Nectar uses the manager's actual hours divided by 24. Honey/hour is native session net honey, so spending may make it negative. Playtime is the native cached baseline, not an invented live timer.

Current live backend: `https://gjranweomntchgvxvsix.supabase.co`. This is a project URL, not a secret. Local Vite environment uses its publishable key; a browser publishable key is not an ingestion/master key.

## Backend setup on a new Supabase project

1. Create a project, then apply `supabase/schema.sql` followed by `supabase/workspace_keys.sql`. The initial schema is intended for a clean project; use migrations for an existing installation. The transactional ingestion function updates existing accounts without running the insert quota trigger, so updates still work at 50 accounts. Per-user advisory locking serializes creation, quota checking and snapshot/history writes.
2. Configure `.env.local` with exactly `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` (a modern publishable key is supported despite the conventional variable name). Never put a service-role key in any `VITE_*` value.
3. Install/login the Supabase CLI, link the project, and deploy:

```sh
supabase link --project-ref YOUR_PROJECT_REF
supabase functions deploy ingest --no-verify-jwt
supabase functions deploy api-keys --no-verify-jwt
supabase functions deploy workspace --no-verify-jwt
supabase secrets set ALLOWED_ORIGINS=https://YOUR_DASHBOARD_DOMAIN,http://localhost:5173,http://127.0.0.1:5173
```

All three functions authenticate inside their handlers: ingest checks a personal key hash in a service-only SQL function, api-keys validates the current Supabase user JWT with `auth.getUser`, workspace checks a service-only master hash. The gateway's legacy JWT check is disabled for this explicit custom-key workflow; that does not bypass function authentication. Edge runtime supplies `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY`; keep the latter server-side only. For local development: `supabase start` then `supabase functions serve --env-file .env.functions --no-verify-jwt`. Set the local service key only in that ignored local file.
4. Open the dashboard and generate a workspace key. No Discord application or email address is required.
5. In Settings, optionally load the demo into your authenticated workspace. Demo seed rows remain ordinary editable accounts. Delete them before connecting 50 real accounts.

### API

POST `/functions/v1/ingest` with `Authorization: Bearer fk_live_…`, Content-Type application/json:

```json
{"name":"Example","roblox_user_id":"123","status":"online","honey":1000,"honey_per_hour":120,"features":{"assist":true},"feather_status":{"hive":{"bees_owned":10,"bees_max":10},"amulets":[],"gear":{},"progress":{},"inventory":{}}}
```

Success: `{ "ok": true, "account_id": "uuid" }`. Invalid/revoked key: 401. Malformed body: 400. Account limit/name conflict: 409. Maximum request is 1 MiB. Payload identity resolution prefers verified user ID, then name. Unknown sections are discarded. Missing top-level snapshot sections retain the previous stored section. SQL changes, history and last-used updates commit together.

POST `/functions/v1/workspace` `{ "action": "create" }` returns a once-only key and single-use session hash. Login: `{ "action": "login", "key": "…" }`. Call Supabase `auth.verifyOtp({token_hash, type:'magiclink'})` to obtain the user's session; no email is involved. POST `/functions/v1/api-keys` with that session JWT accepts create (label), list or revoke (id). List never returns key hashes/raw keys.

RLS isolates all browser data by `auth.uid()`. Ordinary users cannot alter their account limit, account owner or see key hashes. Limit enforcement is in the database, including concurrent ingest. Run `supabase/security-test.sql` in SQL Editor to verify the 51st insert, quota-edit denial, cross-user account/snapshot isolation and private hash columns. Its temporary users and fixtures roll back. Each project's service role must remain private.

Official runtime references: [Supabase Edge authentication](https://supabase.com/docs/guides/functions/auth), [Vite deployment](https://vite.dev/guide/static-deploy.html).

## Deploy the website

See [DEPLOYMENT.md](DEPLOYMENT.md) for the exact Vercel/GitHub/Supabase setup and current connection state. Ordinary updates use Git commands directly; no additional pre-push check gate is required.


Build with `npm run build`; publish `dashboard/dist` on a static host. Vercel: root directory `dashboard`, framework Vite, build `npm run build`, output `dist`; the included rewrite serves SPA routes. Netlify: base `dashboard`, publish `dist`, build `npm run build`; `public/_redirects` supplies the SPA fallback. Configure the two VITE variables in the host build environment and set Edge `ALLOWED_ORIGINS` to the final domain. Production dashboard: https://feather-dashboard-olive.vercel.app. Vercel is linked to GitHub main; Supabase functions/database stay in the existing Feather project. See DEPLOYMENT.md for exact configuration and deployment verification.

## Validation

```sh
npm run typecheck
npm run test
npm run build
node tests/browser.mjs
node tests/live.mjs
node tests/connected.mjs
```

Browser scripts expect the dev server on 127.0.0.1:5173. The live script requires the ignored local workspace key, creates uniquely named temporary fixtures, tests authenticated API/browser flows, and removes its fixtures. It does not test or mutate game inventory. Core tests: `../tools/test_offline.ps1` includes the publisher's schema, single-flight, stopped-owner and no-mutation cases. Screenshots are under the ignored `test-results` folder. Tests report observed scope, not a guarantee of future network availability.

## Decisions

- Latest user secret-key request supersedes the supplied prompt's Discord/email login. Standard Supabase RLS still applies after key login.
- Web dashboard is read-only toward the game. Account/feature labels and imports edit web data, not live game toggles. Game features continue to use the assist's existing authorized rules.
- Script starts unconfigured if no private endpoint/key exists. No secret is embedded in source. Actual current connected non-excluded sessions are paired during maintenance; future accounts can use the same private workspace key.
- All key operations run server-side. Missing numeric game facts show “—”; no invented stats. Demo mode never pretends to be live.
- Feature signatures sort keys canonically, so equivalent objects group consistently. Nectar averages exclude unknown reports. Stale heartbeats become offline after two minutes.
- The original prompt's full-source delivery is available as `SOURCE_DELIVERY.md` generated from the repository, rather than thousands of lines in chat.
- Future work: calculators, public hive sharing, trading, admin pages, quest lists, owner-key rotation/recovery and optional CAPTCHA for public workspace creation.

The Hive panel uses stored x/y coordinates in a staggered honeycomb, with gifted borders, per-bee levels and a composition list showing total and gifted copies. Legacy demo top-only snapshots are labelled incomplete.

Bee art corrections295: colors come from connected native BeeTypes body/face metadata; regular PNG faces keep black details via multiplicative RGB tint. Missing Precise, Spicy, Fuzzy and Vector faces use public Roblox asset-delivery sprite sheets bound to their native FaceOutline IDs. Sprite sampling uses SVG luminance masks without altering original game assets. Comparison cards use a container-sized stacked view.

Latest human art correction: all46 native bee types now use their actual game Thumbnail/GiftedThumbnail PNGs (92 files), read through the connected Roblox MCP and obtained from their exact public Roblox asset IDs. Hive cells and composition icons no longer reconstruct faces or tint/crop outline sheets. The original normal/gifted artwork is preserved.

Human art correction: the hive grid retains flat face PNGs. Only Precise uses the split-sheet placement; Spicy, Vector and Fuzzy use their complete single-image bounds so their faces are not cropped. The composition list keeps the native 3D bee model thumbnails.
