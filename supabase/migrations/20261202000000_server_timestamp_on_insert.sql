-- Stamp updated_at on INSERT as well as UPDATE.
--
-- Devices pull only rows whose updated_at is after their last sync. The
-- trigger used to fire on UPDATE only, so a brand-new row kept the timestamp
-- the device sent: the time it was created on the phone. A transaction created
-- offline at 09:00 and uploaded at 12:00 was therefore invisible to a device
-- that had already synced at 11:00. The server clock now owns updated_at for
-- every write.
--
-- Clients run one full pull after upgrading, so rows already missed are
-- recovered (see SyncEngine and SettingsKeys.fullRepullDone).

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
      'create trigger %I before insert or update on public.%I '
      || 'for each row execute function public.set_row_updated_at()',
      sync_table || '_set_updated_at', sync_table
    );
  end loop;
end $$;

drop trigger if exists user_preferences_set_updated_at on public.user_preferences;
create trigger user_preferences_set_updated_at
  before insert or update on public.user_preferences
  for each row execute function public.set_row_updated_at();
