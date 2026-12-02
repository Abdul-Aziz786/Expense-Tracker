-- Expense Manager — initial cloud schema.
--
-- Run this in the Supabase SQL editor (or with the Supabase CLI) before using
-- a build compiled with SUPABASE_URL / SUPABASE_ANON_KEY.
--
-- Design notes:
--   * Every row belongs to exactly one auth user (`user_id`). Row Level
--     Security is the only thing standing between accounts, so it is enabled
--     on every table and all four write/read operations are scoped to
--     auth.uid().
--   * Deletes are soft tombstones (`deleted_at`) — the app never hard-deletes
--     synchronized rows. Rows may still be hard-deleted by the owner.
--   * `base_snapshot` and `field_revisions` are JSON encoded as TEXT because
--     the Flutter client sends them as strings. The client performs a
--     three-way merge locally; these columns only transport the metadata.
--   * `updated_at` is refreshed by a trigger so incremental pulls
--     (`updated_at > lastSyncAt`) are reliable even across devices.
--   * IDs are client-generated UUIDv4 values rather than UUIDv7 or identity
--     keys: rows are created offline and must merge without a round trip.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Shared trigger
-- ---------------------------------------------------------------------------

create or replace function public.set_row_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table if not exists public.accounts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  sync_status text not null default 'synced',
  base_snapshot text not null default '{}',
  field_revisions text not null default '{}',
  base_updated_at timestamptz,
  name text not null,
  type text not null default 'cash' check (type in ('cash', 'bank', 'creditCard', 'wallet', 'savings')),
  currency_code text not null default 'USD',
  is_default boolean not null default false,
  color_value bigint,
  note text not null default ''
);

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  sync_status text not null default 'synced',
  base_snapshot text not null default '{}',
  field_revisions text not null default '{}',
  base_updated_at timestamptz,
  name text not null,
  type text not null default 'expense' check (type in ('expense', 'income')),
  icon_name text not null default 'category',
  color_value bigint,
  archived boolean not null default false,
  is_custom boolean not null default true,
  sort_order integer not null default 0
);

create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  sync_status text not null default 'synced',
  base_snapshot text not null default '{}',
  field_revisions text not null default '{}',
  base_updated_at timestamptz,
  account_id text not null,
  category_id text not null,
  type text not null default 'expense' check (type in ('expense', 'income')),
  amount_cents bigint not null check (amount_cents >= 0),
  note text not null default '',
  occurred_at timestamptz not null default now(),
  attachment_path text,
  is_recurring boolean not null default false,
  recurring_rule_id text
);

create table if not exists public.budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  sync_status text not null default 'synced',
  base_snapshot text not null default '{}',
  field_revisions text not null default '{}',
  base_updated_at timestamptz,
  month_key text not null,
  amount_cents bigint not null check (amount_cents >= 0)
);

create table if not exists public.category_budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  sync_status text not null default 'synced',
  base_snapshot text not null default '{}',
  field_revisions text not null default '{}',
  base_updated_at timestamptz,
  month_key text not null,
  category_id text not null,
  amount_cents bigint not null check (amount_cents >= 0)
);

create table if not exists public.goals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  sync_status text not null default 'synced',
  base_snapshot text not null default '{}',
  field_revisions text not null default '{}',
  base_updated_at timestamptz,
  name text not null,
  target_cents bigint not null check (target_cents >= 0),
  saved_cents bigint not null default 0 check (saved_cents >= 0),
  target_date timestamptz,
  icon_name text not null default 'savings'
);

create table if not exists public.recurring_rules (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  sync_status text not null default 'synced',
  base_snapshot text not null default '{}',
  field_revisions text not null default '{}',
  base_updated_at timestamptz,
  name text not null,
  type text not null default 'expense' check (type in ('expense', 'income')),
  amount_cents bigint not null check (amount_cents >= 0),
  category_id text not null,
  account_id text not null,
  note text not null default '',
  frequency text not null default 'monthly' check (frequency in ('daily', 'weekly', 'monthly', 'yearly')),
  next_run_date timestamptz not null,
  last_created_at timestamptz,
  is_active boolean not null default true
);

-- ---------------------------------------------------------------------------
-- Indexes for the incremental pull query (user_id + updated_at) and tombstone
-- aware local queries.
-- ---------------------------------------------------------------------------

create index if not exists accounts_user_updated_idx on public.accounts (user_id, updated_at);
create index if not exists categories_user_updated_idx on public.categories (user_id, updated_at);
create index if not exists transactions_user_updated_idx on public.transactions (user_id, updated_at);
create index if not exists budgets_user_updated_idx on public.budgets (user_id, updated_at);
create index if not exists category_budgets_user_updated_idx on public.category_budgets (user_id, updated_at);
create index if not exists goals_user_updated_idx on public.goals (user_id, updated_at);
create index if not exists recurring_rules_user_updated_idx on public.recurring_rules (user_id, updated_at);

create index if not exists transactions_user_deleted_idx on public.transactions (user_id, deleted_at);
create index if not exists budgets_user_month_idx on public.budgets (user_id, month_key);
create index if not exists category_budgets_user_month_idx on public.category_budgets (user_id, month_key);

-- ---------------------------------------------------------------------------
-- Keep updated_at monotonic on every update. Dropping first makes this migration
-- safe to re-run (Postgres has no CREATE TRIGGER IF NOT EXISTS).
-- ---------------------------------------------------------------------------

do $$
declare
  sync_table text;
begin
  foreach sync_table in array array[
    'accounts', 'categories', 'transactions', 'budgets',
    'category_budgets', 'goals', 'recurring_rules'
  ] loop
    execute format(
      'drop trigger if exists %I on public.%I',
      sync_table || '_set_updated_at', sync_table
    );
    execute format(
      'create trigger %I before update on public.%I '
      || 'for each row execute function public.set_row_updated_at()',
      sync_table || '_set_updated_at', sync_table
    );
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- Row Level Security. The anon key is publishable by design; these policies
-- are what keep one user's financial data away from another user.
-- ---------------------------------------------------------------------------

alter table public.accounts enable row level security;
alter table public.categories enable row level security;
alter table public.transactions enable row level security;
alter table public.budgets enable row level security;
alter table public.category_budgets enable row level security;
alter table public.goals enable row level security;
alter table public.recurring_rules enable row level security;

-- The app connects as `authenticated` (never as the table owner), and `anon`
-- has no table privileges below, so FORCE ROW LEVEL SECURITY is unnecessary.
-- Wrapping auth.uid() in a scalar subquery lets Postgres cache the JWT lookup
-- once per statement instead of evaluating it for every row.

-- Clean up policy names used by early drafts of this migration.
drop policy if exists "select own category budgets" on public.category_budgets;
drop policy if exists "insert own category budgets" on public.category_budgets;
drop policy if exists "update own category budgets" on public.category_budgets;
drop policy if exists "delete own category budgets" on public.category_budgets;
drop policy if exists "select own recurring rules" on public.recurring_rules;
drop policy if exists "insert own recurring rules" on public.recurring_rules;
drop policy if exists "update own recurring rules" on public.recurring_rules;
drop policy if exists "delete own recurring rules" on public.recurring_rules;

do $$
declare
  sync_table text;
  select_policy text;
  insert_policy text;
  update_policy text;
  delete_policy text;
begin
  foreach sync_table in array array[
    'accounts', 'categories', 'transactions', 'budgets',
    'category_budgets', 'goals', 'recurring_rules'
  ] loop
    select_policy := 'select own ' || sync_table;
    insert_policy := 'insert own ' || sync_table;
    update_policy := 'update own ' || sync_table;
    delete_policy := 'delete own ' || sync_table;

    execute format('drop policy if exists %I on public.%I', select_policy, sync_table);
    execute format('drop policy if exists %I on public.%I', insert_policy, sync_table);
    execute format('drop policy if exists %I on public.%I', update_policy, sync_table);
    execute format('drop policy if exists %I on public.%I', delete_policy, sync_table);

    execute format(
      'create policy %I on public.%I for select to authenticated '
      || 'using ((select auth.uid()) = user_id)',
      select_policy, sync_table
    );
    execute format(
      'create policy %I on public.%I for insert to authenticated '
      || 'with check ((select auth.uid()) = user_id)',
      insert_policy, sync_table
    );
    execute format(
      'create policy %I on public.%I for update to authenticated '
      || 'using ((select auth.uid()) = user_id) '
      || 'with check ((select auth.uid()) = user_id)',
      update_policy, sync_table
    );
    execute format(
      'create policy %I on public.%I for delete to authenticated '
      || 'using ((select auth.uid()) = user_id)',
      delete_policy, sync_table
    );
  end loop;
end $$;

-- Defense in depth: anonymous callers get no table privileges at all.
revoke all on public.accounts from anon;
revoke all on public.categories from anon;
revoke all on public.transactions from anon;
revoke all on public.budgets from anon;
revoke all on public.category_budgets from anon;
revoke all on public.goals from anon;
revoke all on public.recurring_rules from anon;

grant select, insert, update, delete on
  public.accounts,
  public.categories,
  public.transactions,
  public.budgets,
  public.category_budgets,
  public.goals,
  public.recurring_rules
to authenticated;
