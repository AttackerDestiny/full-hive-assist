-- Feather Dashboard — Supabase / Postgres schema
-- Run entire file in Supabase SQL Editor (or `supabase db push`).
-- Requires: Supabase project (Postgres 15+). pgcrypto lives in `extensions` on Supabase; not needed here.

-- ---------------------------------------------------------------
-- 0. Shared helpers
-- ---------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- ---------------------------------------------------------------
-- 1. Profiles (1:1 with auth.users)
-- ---------------------------------------------------------------
create table if not exists public.profiles (
  id            uuid primary key references auth.users(id) on delete cascade,
  display_name  text,
  avatar_url    text,
  account_limit int  not null default 50 check (account_limit between 1 and 1000),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

alter table public.profiles enable row level security;

drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
  on public.profiles for select
  using ((select auth.uid()) = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id and account_limit between 1 and 1000);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, display_name, avatar_url)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name', split_part(coalesce(new.email,'user'), '@', 1)),
    new.raw_user_meta_data->>'avatar_url'
  )
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------
-- 2. Accounts (max 50 per user by default -> profiles.account_limit)
-- ---------------------------------------------------------------
create table if not exists public.accounts (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null references auth.users(id) on delete cascade,
  roblox_user_id    text,
  name              text not null check (char_length(name) between 1 and 60),
  status            text not null default 'offline' check (status in ('online','idle','offline')),
  last_seen_at      timestamptz,
  honey             bigint not null default 0,
  honey_per_hour    bigint not null default 0,
  features          jsonb  not null default '{}'::jsonb,        -- { feature_key: bool | number | string }
  feature_signature text   not null default '',                  -- md5(canonical features::text) set by trigger
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  unique (user_id, name)
);

create index if not exists accounts_user_id_idx on public.accounts (user_id);
create index if not exists accounts_user_sig_idx on public.accounts (user_id, feature_signature);

alter table public.accounts enable row level security;

drop policy if exists "accounts_select_own" on public.accounts;
create policy "accounts_select_own"
  on public.accounts for select
  using ((select auth.uid()) = user_id);

drop policy if exists "accounts_insert_own" on public.accounts;
create policy "accounts_insert_own"
  on public.accounts for insert
  with check ((select auth.uid()) = user_id);

drop policy if exists "accounts_update_own" on public.accounts;
create policy "accounts_update_own"
  on public.accounts for update
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "accounts_delete_own" on public.accounts;
create policy "accounts_delete_own"
  on public.accounts for delete
  using ((select auth.uid()) = user_id);

drop trigger if exists accounts_set_updated_at on public.accounts;
create trigger accounts_set_updated_at
  before update on public.accounts
  for each row execute function public.set_updated_at();

-- stable grouping signature: canonical jsonb text -> md5
create or replace function public.set_feature_signature()
returns trigger language plpgsql as $$
begin
  if new.features is null then
    new.features := '{}'::jsonb;
  end if;
  new.feature_signature := md5(new.features::text);
  return new;
end $$;

drop trigger if exists accounts_feature_signature on public.accounts;
create trigger accounts_feature_signature
  before insert or update of features on public.accounts
  for each row execute function public.set_feature_signature();

-- prevent user_id reassignment
create or replace function public.freeze_account_owner()
returns trigger language plpgsql as $$
begin
  if new.user_id is distinct from old.user_id then
    raise exception 'user_id is immutable on accounts';
  end if;
  return new;
end $$;

drop trigger if exists accounts_freeze_owner on public.accounts;
create trigger accounts_freeze_owner
  before update on public.accounts
  for each row execute function public.freeze_account_owner();

-- enforce per-user account limit (default 50, overridable via profiles.account_limit)
create or replace function public.enforce_account_limit()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  lim int;
  cnt int;
begin
  -- serialize concurrent inserts per user
  perform pg_advisory_xact_lock(hashtext(new.user_id::text));

  select coalesce(account_limit, 50) into lim
  from public.profiles where id = new.user_id;
  if lim is null then lim := 50; end if;

  select count(*) into cnt
  from public.accounts where user_id = new.user_id;

  if cnt >= lim then
    raise exception 'ACCOUNT_LIMIT_REACHED: % of % accounts used', cnt, lim
      using errcode = 'P0001';
  end if;
  return new;
end $$;

drop trigger if exists accounts_enforce_limit on public.accounts;
create trigger accounts_enforce_limit
  before insert on public.accounts
  for each row execute function public.enforce_account_limit();

-- ---------------------------------------------------------------
-- 3. Feature groups (view; RLS inherited because security_invoker)
-- ---------------------------------------------------------------
create or replace view public.account_feature_groups
with (security_invoker = true) as
select
  a.user_id,
  a.feature_signature,
  a.features,
  count(*)::int as account_count,
  jsonb_agg(
    jsonb_build_object(
      'id', a.id,
      'name', a.name,
      'status', a.status,
      'last_seen_at', a.last_seen_at,
      'honey', a.honey,
      'honey_per_hour', a.honey_per_hour
    ) order by a.name
  ) as accounts
from public.accounts a
group by a.user_id, a.feature_signature, a.features;

grant select on public.account_feature_groups to authenticated;

-- ---------------------------------------------------------------
-- 4. Feather Status (one latest snapshot per account)
-- ---------------------------------------------------------------
create table if not exists public.feather_status (
  account_id  uuid primary key references public.accounts(id) on delete cascade,
  user_id     uuid not null references auth.users(id) on delete cascade,
  hive        jsonb not null default '{}'::jsonb,
  amulets     jsonb not null default '{}'::jsonb,
  gear        jsonb not null default '{}'::jsonb,
  progress    jsonb not null default '{}'::jsonb,
  inventory   jsonb not null default '{}'::jsonb,
  updated_at  timestamptz not null default now()
);

create index if not exists feather_status_user_idx on public.feather_status (user_id);

alter table public.feather_status enable row level security;

drop policy if exists "feather_status_select_own" on public.feather_status;
create policy "feather_status_select_own"
  on public.feather_status for select
  using ((select auth.uid()) = user_id);

drop policy if exists "feather_status_insert_own" on public.feather_status;
create policy "feather_status_insert_own"
  on public.feather_status for insert
  with check ((select auth.uid()) = user_id and exists (
    select 1 from public.accounts a where a.id = account_id and a.user_id = (select auth.uid())
  ));

drop policy if exists "feather_status_update_own" on public.feather_status;
create policy "feather_status_update_own"
  on public.feather_status for update
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id and exists (
    select 1 from public.accounts a where a.id = account_id and a.user_id = (select auth.uid())
  ));

drop policy if exists "feather_status_delete_own" on public.feather_status;
create policy "feather_status_delete_own"
  on public.feather_status for delete
  using ((select auth.uid()) = user_id);

drop trigger if exists feather_status_set_updated_at on public.feather_status;
create trigger feather_status_set_updated_at
  before update on public.feather_status
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------
-- 5. Feather Status history (for graph view)
-- ---------------------------------------------------------------
create table if not exists public.feather_status_history (
  id             bigint generated always as identity primary key,
  account_id     uuid not null references public.accounts(id) on delete cascade,
  user_id        uuid not null references auth.users(id) on delete cascade,
  recorded_at    timestamptz not null default now(),
  honey          bigint,
  pollen         bigint,
  honey_per_hour bigint,
  progress       jsonb not null default '{}'::jsonb
);

create index if not exists feather_history_account_time_idx
  on public.feather_status_history (account_id, recorded_at desc);

alter table public.feather_status_history enable row level security;

drop policy if exists "feather_history_select_own" on public.feather_status_history;
create policy "feather_history_select_own"
  on public.feather_status_history for select
  using ((select auth.uid()) = user_id);

drop policy if exists "feather_history_insert_own" on public.feather_status_history;
create policy "feather_history_insert_own"
  on public.feather_status_history for insert
  with check ((select auth.uid()) = user_id and exists (
    select 1 from public.accounts a where a.id = account_id and a.user_id = (select auth.uid())
  ));

drop policy if exists "feather_history_delete_own" on public.feather_status_history;
create policy "feather_history_delete_own"
  on public.feather_status_history for delete
  using ((select auth.uid()) = user_id);

-- ---------------------------------------------------------------
-- 6. API keys for ingestion (hashed, never stored plaintext)
-- ---------------------------------------------------------------
create table if not exists public.api_keys (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users(id) on delete cascade,
  label        text not null default 'default',
  key_hash     text not null unique,
  last_used_at timestamptz,
  created_at   timestamptz not null default now()
);

alter table public.api_keys enable row level security;

drop policy if exists "api_keys_select_own" on public.api_keys;
create policy "api_keys_select_own"
  on public.api_keys for select
  using ((select auth.uid()) = user_id);

drop policy if exists "api_keys_delete_own" on public.api_keys;
create policy "api_keys_delete_own"
  on public.api_keys for delete
  using ((select auth.uid()) = user_id);

-- NOTE: inserts happen only through the `api-keys` Edge Function with the
-- service-role key (raw key generated there, SHA-256 stored in key_hash).

-- ---------------------------------------------------------------
-- 7. Realtime (optional): broadcast account + status updates to the UI
-- ---------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'accounts'
  ) then
    alter publication supabase_realtime add table public.accounts;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'feather_status'
  ) then
    alter publication supabase_realtime add table public.feather_status;
  end if;
exception when others then null;
end $$;

-- Hardening: only the service role may change quotas or inspect key hashes.
create or replace function public.freeze_profile_quota()
returns trigger language plpgsql set search_path=public as $$
begin
 if (new.id is distinct from old.id or new.account_limit is distinct from old.account_limit)
    and current_user not in ('postgres','service_role','supabase_admin') then
   raise exception 'Profile identity and account limit are managed by the service';
 end if;
 return new;
end $$;
drop trigger if exists profiles_freeze_quota on public.profiles;
create trigger profiles_freeze_quota before update on public.profiles for each row execute function public.freeze_profile_quota();
revoke all on public.api_keys from anon, authenticated;
grant select(id,user_id,label,last_used_at,created_at),delete on public.api_keys to authenticated;
alter table public.feather_status alter column amulets set default '[]'::jsonb;
create unique index if not exists accounts_roblox_identity on public.accounts(user_id,roblox_user_id) where roblox_user_id is not null;
alter table public.accounts add constraint accounts_features_object check (jsonb_typeof(features)='object');
-- Serializes resolution, rename, quota check, snapshot and history in ONE transaction.
create or replace function public.ingest_snapshot(p_key_hash text,p_body jsonb)
returns uuid language plpgsql security definer set search_path=public as $$
declare u uuid; aid uuid; rid text; nm text; f jsonb; ss jsonb;
begin
 select user_id into u from public.api_keys where key_hash=p_key_hash;
 if u is null then raise exception 'INVALID_API_KEY' using errcode='28000'; end if;
 perform pg_advisory_xact_lock(hashtext(u::text));
 nm=p_body->>'name'; rid=nullif(p_body->>'roblox_user_id','');
 if rid is not null then select id into aid from public.accounts where user_id=u and roblox_user_id=rid; end if;
 if aid is null then select id into aid from public.accounts where user_id=u and name=nm; end if;
 if aid is null then
  insert into public.accounts(user_id,name,roblox_user_id) values(u,nm,rid) returning id into aid;
 end if;
 update public.accounts set name=nm,roblox_user_id=coalesce(rid,roblox_user_id),status=coalesce(p_body->>'status','online'),last_seen_at=now(),
 honey=coalesce((p_body->>'honey')::bigint,honey),honey_per_hour=coalesce((p_body->>'honey_per_hour')::bigint,honey_per_hour),features=coalesce(p_body->'features',features)
 where id=aid;
 f=coalesce(p_body->'feather_status','{}'::jsonb);
 select jsonb_build_object('hive',hive,'amulets',amulets,'gear',gear,'progress',progress,'inventory',inventory) into ss from public.feather_status where account_id=aid;
 f=coalesce(ss,'{}'::jsonb)||f;
 insert into public.feather_status(account_id,user_id,hive,amulets,gear,progress,inventory)
 values(aid,u,coalesce(f->'hive','{}'),coalesce(f->'amulets','[]'),coalesce(f->'gear','{}'),coalesce(f->'progress','{}'),coalesce(f->'inventory','{}'))
 on conflict(account_id) do update set hive=excluded.hive,amulets=excluded.amulets,gear=excluded.gear,progress=excluded.progress,inventory=excluded.inventory;
 insert into public.feather_status_history(account_id,user_id,honey,honey_per_hour,pollen,progress)
 select aid,u,honey,honey_per_hour,(f->'progress'->>'pollen')::bigint,coalesce(f->'progress','{}') from public.accounts where id=aid;
 update public.api_keys set last_used_at=now() where key_hash=p_key_hash;
 return aid;
end $$;
revoke all on function public.ingest_snapshot(text,jsonb) from public,anon,authenticated;
grant execute on function public.ingest_snapshot(text,jsonb) to service_role;
