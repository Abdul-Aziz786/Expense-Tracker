-- Normalize legacy cloud sync metadata.
--
-- Older clients copied their local outbox status into Supabase, so pushed rows
-- stayed as `pendingCreate` (and tombstones as `pendingDelete`) forever. Local
-- pending statuses belong in SQLite only; a Supabase row has already been
-- accepted by the cloud and must be `synced`. Deletion state is represented by
-- `deleted_at`, not by `sync_status`.
--
-- Run with the Supabase CLI or in the SQL editor. The updated_at trigger will
-- refresh these rows so incremental pulls see the normalized metadata.

do $$
declare
  sync_table text;
begin
  foreach sync_table in array array[
    'accounts', 'categories', 'transactions', 'budgets',
    'category_budgets', 'goals', 'recurring_rules'
  ] loop
    execute format(
      'update public.%I set sync_status = ''synced'' where sync_status <> ''synced''',
      sync_table
    );
  end loop;
end $$;
