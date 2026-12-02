-- Expense Manager — user-scoped preferences.
--
-- The Settings currency is a preference of the signed-in account, not of the
-- device. One row per auth user keeps it identical after signing in on another
-- device. Guest mode never writes here; the app only calls these APIs while a
-- Supabase session is active.
--
-- The table is granted to `authenticated` explicitly because new `public`
-- tables are no longer exposed to the Data API automatically. RLS restricts
-- every operation to the row owned by auth.uid().

create table if not exists public.user_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  currency_code text not null default 'USD'
    check (currency_code ~ '^[A-Z]{3}$'),
  updated_at timestamptz not null default now()
);

drop trigger if exists user_preferences_set_updated_at
  on public.user_preferences;
create trigger user_preferences_set_updated_at
  before update on public.user_preferences
  for each row execute function public.set_row_updated_at();

alter table public.user_preferences enable row level security;

revoke all on public.user_preferences from anon;
revoke all on public.user_preferences from authenticated;
grant select, insert, update, delete on public.user_preferences to authenticated;

drop policy if exists "select own user preferences" on public.user_preferences;
drop policy if exists "insert own user preferences" on public.user_preferences;
drop policy if exists "update own user preferences" on public.user_preferences;
drop policy if exists "delete own user preferences" on public.user_preferences;

create policy "select own user preferences"
  on public.user_preferences for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "insert own user preferences"
  on public.user_preferences for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "update own user preferences"
  on public.user_preferences for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "delete own user preferences"
  on public.user_preferences for delete to authenticated
  using ((select auth.uid()) = user_id);
