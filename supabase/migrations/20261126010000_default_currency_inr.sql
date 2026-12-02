-- The product default display/account currency is INR. Existing rows keep their
-- explicit values; only future rows pick up the new default.
alter table public.accounts
  alter column currency_code set default 'INR';

alter table public.user_preferences
  alter column currency_code set default 'INR';
