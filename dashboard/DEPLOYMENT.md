# Production deployment

Source: https://github.com/AttackerDestiny/full-hive-assist (`main`).
Frontend: Vercel project with root directory `dashboard`.
Backend: existing Supabase project `gjranweomntchgvxvsix`, https://gjranweomntchgvxvsix.supabase.co.

## Current state

The backend already hosts the database, authentication and three Edge Functions. Both provider apps are installed; Supabase MCP access was verified. Vercel CLI sign-in succeeded as attackerdestiny, and project `feather-dashboard` was created under Ball (`ball-beba`, project ID `prj_8IWtQjY4TkFqaaBwBfWP796ClCHh`). Its root is `dashboard`, framework Vite, Node24, build/install/output configured; public Supabase browser variables are installed for Production and Preview. Native Vercel Git linking requires the user to authorize the Vercel GitHub app for this repository. Backend continuous deployment additionally needs its GitHub Actions deployment credential. A production URL and end-to-end verification will be recorded after deployment.

## One-time provider setup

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

CLI version3.8.0 was checked against its official command help: hosted commands use `--remote=<project-ref>`; function deployment uses `--use-api` without Docker. The `verify_jwt=false` values in config.toml retain the existing handlers' own key/JWT authentication.

References: https://vercel.com/docs/git, https://vercel.com/docs/frameworks/frontend/vite, https://supabase.com/docs/guides/functions/examples/github-actions.
