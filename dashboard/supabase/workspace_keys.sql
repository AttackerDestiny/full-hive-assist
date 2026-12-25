-- Workspace master keys authenticate the dashboard and also ingest snapshots.
create table public.workspace_keys (
 user_id uuid primary key references auth.users(id) on delete cascade,
 key_hash text not null unique,
 created_at timestamptz not null default now()
);
alter table public.workspace_keys enable row level security;
revoke all on public.workspace_keys from public,anon,authenticated;
grant all on public.workspace_keys to service_role;
