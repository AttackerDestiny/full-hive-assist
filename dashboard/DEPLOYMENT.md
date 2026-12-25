# Production deployment

Source: https://github.com/AttackerDestiny/full-hive-assist (`main`).
Frontend: Vercel project with root directory `dashboard`.
Backend: existing Supabase project `gjranweomntchgvxvsix`, https://gjranweomntchgvxvsix.supabase.co.

## Current state

Production dashboard: **https://feather-dashboard-olive.vercel.app** (also https://feather-dashboard-ball-beba.vercel.app).

Vercel project `feather-dashboard` is under Ball (`ball-beba`, ID `prj_8IWtQjY4TkFqaaBwBfWP796ClCHh`) and is connected to `AttackerDestiny/full-hive-assist`, production branch `main`. Its root is `dashboard`, framework Vite, Node24, with public Supabase browser variables for Production and Preview. The existing Supabase project/database/account rows are reused. GitHub's Supabase deployment credential is configured and the backend workflow is enabled. Exact approved browser origins are versioned in `_shared/deployment.ts` and mirrored in the repository deployment variable; arbitrary Vercel preview origins are not allowed.

Initial production deployment: `dpl_Bde4s8kS5ERLE4HFQouvza3tvMUA`, built successfully from the uploaded Git-synced source. Git-triggered deployment and end-to-end results are recorded below.

## Recreate this setup in another environment

1. Connect the user's Vercel and Supabase accounts. Reuse the existing Supabase project; do not create a second database/workspace or replace existing account data.
2. Import `AttackerDestiny/full-hive-assist` into Vercel. Select `dashboard` as Root Directory, Vite, Node24, production branch `main`. The included `vercel.json` installs with `npm ci`, builds with `npm run build`, publishes `dist` and supports direct SPA links.
3. Add Vercel Production/Preview `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` from the existing local environment or verified Supabase public project keys. Only the public/publishable browser key belongs in VITE variables; service-role, workspace, ingestion and deployment credentials remain private.
4. Deploy, record the assigned production domain here, and set Supabase `ALLOWED_ORIGINS` to that exact HTTPS origin plus approved local development origins. Add custom domains explicitly. Never allow every `*.vercel.app` origin. No email/OAuth redirect setup is needed for the existing secret-key session flow.
5. Add GitHub Actions secret `SUPABASE_ACCESS_TOKEN` with deployment access to the existing project. Set repository variable `SUPABASE_ALLOWED_ORIGINS` to the same approved list. `SUPABASE_PROJECT_REF` already identifies the existing project. Finally set `SUPABASE_DEPLOY_ENABLED=true` and dispatch the backend workflow once. It deploys the three existing functions with their current custom-auth configuration; it does not delete other functions or reset the database.
6. Open the production domain, sign in with the existing local private workspace key, confirm real account snapshots and a fresh heartbeat, open an account/hive URL directly, and verify API authentication and production CORS. Do not put a workspace key in a URL or public deployment.

## Push workflow

Git commit/push are ordinary commands, without a separate confirmation or pre-push test/check gate:

```powershell
git add dashboard .github AGENTS.md .gitignore
git commit -m "Update Feather dashboard"
git push origin main
```

Vercel's Git integration automatically deploys `main` after it is linked. The Supabase workflow automatically publishes backend function/config changes after its one-time credential setup. There is no manual `vercel deploy` step for ordinary Git changes and no added test job before pushing. Platform build/compilation is part of deployment itself.

SQL schema and workspace-key bootstrap definitions are versioned under `dashboard/supabase/`. Do not replay bootstrap SQL on the existing production database. Future schema changes need proper versioned migrations rather than destructive resets. Database rows, generated workspace keys, access tokens and local private session files are not Git source.

CLI version3.8.0 was checked against its official command help: hosted commands use `--remote=<project-ref>`; function deployment uses `--use-api --import-map supabase/functions/deno.json` without Docker. The `verify_jwt=false` values in config.toml retain the existing handlers' own key/JWT authentication.

References: https://vercel.com/docs/git, https://vercel.com/docs/frameworks/frontend/vite, https://supabase.com/docs/guides/functions/examples/github-actions.

## Hosting verification (2026-12-25)

GitHub-triggered production deployment `dpl_7Qu2bMzcd2WRGXfpDZRiZhqYp2uV` reached READY after commit `55a049d`. Supabase workflow run `51741553411` completed successfully, deploying all three functions. The deployment command explicitly supplies `supabase/functions/deno.json` as the import map; omitting it caused the initial server-side bundle failure.

Production key login, all 11 existing accounts, direct account-route refresh, Yzzz hive/status and honey history passed browser verification without console errors. All three function preflights return 204 with the exact production origin. Missing API authentication and an invalid workspace login key return 401; an unknown workspace action returns 400. Existing production rows and keys were retained.

Read-only production browser verification can be run with `node tests/production.mjs` from `dashboard`. It reads the ignored local workspace key and never prints it; it is not a pre-push hook or CI gate.
