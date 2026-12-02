-- Idempotent reset + standard demo data for test@email.com.
--
-- Run this in the Supabase SQL editor after creating that auth user.
-- It resolves the user id from auth.users, hard-deletes every synchronized
-- row owned by the user, then re-inserts a fixed dataset. IDs are UUID v5
-- (Namespace.url) so re-running produces exactly the same primary keys.
-- Payloads mirror supabase/reset_test_user.py and the camelCase field names
-- in lib/sync/sync_record.dart.

begin;

do $$
declare
  v_user_id uuid;
  v_now timestamptz := now();
  v_month text := to_char(now() at time zone 'UTC', 'YYYY-MM');
begin
  select id into v_user_id from auth.users where email = 'test@email.com';
  if v_user_id is null then
    raise exception 'test@email.com does not exist in auth.users; create the user first';
  end if;

  -- Transport metadata is JSON encoded TEXT. base_snapshot uses the Dart
  -- camelCase field names; field_revisions maps each field to a revision.
  drop function if exists pg_temp.seed_snapshot(jsonb);
  drop function if exists pg_temp.seed_revisions(jsonb, timestamptz);

  create function pg_temp.seed_snapshot(p_fields jsonb)
  returns text language sql immutable
  as $fn$ select p_fields::text $fn$;

  create function pg_temp.seed_revisions(p_fields jsonb, p_at timestamptz)
  returns text language sql stable
  as $fn$
    select coalesce(
      (
        select jsonb_object_agg(
          key,
          jsonb_build_object(
            'at', to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
            'device', 'seed'
          )
        )
        from jsonb_object_keys(p_fields) as key
      ),
      '{}'::jsonb
    )::text
  $fn$;

  -- UUID v5 helper matching Python uuid.uuid5(NAMESPACE_URL, key). pgcrypto is
  -- enabled by the initial migration, so the SHA-1 digest is available here.
  drop function if exists pg_temp.seed_uuid_v5(text);
  create function pg_temp.seed_uuid_v5(p_key text)
  returns uuid language plpgsql immutable
  as $fn$
  declare
    v_bytes bytea;
  begin
    v_bytes := digest(
      decode('6ba7b8119dad11d180b400c04fd430c8', 'hex') || convert_to(p_key, 'UTF8'),
      'sha1'
    );
    v_bytes := set_byte(v_bytes, 6, (get_byte(v_bytes, 6) & 16#0f) | 16#50);
    v_bytes := set_byte(v_bytes, 8, (get_byte(v_bytes, 8) & 16#3f) | 16#80);
    return encode(substr(v_bytes, 1, 16), 'hex')::uuid;
  end;
  $fn$;

  delete from public.accounts where user_id = v_user_id;
  delete from public.categories where user_id = v_user_id;
  delete from public.transactions where user_id = v_user_id;
  delete from public.budgets where user_id = v_user_id;
  delete from public.category_budgets where user_id = v_user_id;
  delete from public.goals where user_id = v_user_id;
  delete from public.recurring_rules where user_id = v_user_id;

  -- 1/7 accounts: key = default-account:<name>
  with src(id, name, type, is_default) as (
    values
      ('df5202d8-4f04-558d-9f78-702f108df052'::uuid, 'Cash'::text, 'cash'::text, true),
      ('06ffeb14-11bc-5e29-9a69-0d35b1a364b5'::uuid, 'Bank Account'::text, 'bank'::text, false),
      ('f2506b72-ff02-55d3-996e-58630c6516e0'::uuid, 'Credit Card'::text, 'creditCard'::text, false),
      ('c9004642-4971-5cd2-b232-613eff725a3d'::uuid, 'Wallet'::text, 'wallet'::text, false),
      ('6689364f-7387-5aa5-bc52-d2d6394e1ae6'::uuid, 'Savings Account'::text, 'savings'::text, false)
  ), enriched as (
    select src.*, jsonb_build_object(
      'name', src.name,
      'type', src.type,
      'currencyCode', 'INR',
      'isDefault', src.is_default,
      'colorValue', null::bigint,
      'note', ''
    ) as meta from src
  )
  insert into public.accounts (
    id, user_id, created_at, updated_at, deleted_at, sync_status,
    base_snapshot, field_revisions, base_updated_at,
    name, type, currency_code, is_default, color_value, note
  )
  select
    e.id, v_user_id, v_now, v_now, null, 'synced',
    pg_temp.seed_snapshot(e.meta), pg_temp.seed_revisions(e.meta, v_now), null,
    e.name, e.type, 'INR', e.is_default, null, ''
  from enriched e;

  -- 2/7 categories: key = default-category:<expense|income>:<name>
  with src(id, name, type, icon_name, color_value, sort_order) as (
    values
      ('3e9600f4-48f9-5350-b207-48b19094cdd7'::uuid, 'Food'::text, 'expense'::text, 'restaurant'::text, 4294930499::bigint, 0),
      ('00dcf28d-4e35-5ce3-b3df-83f083c0967f'::uuid, 'Travel'::text, 'expense'::text, 'flight'::text, 4282557941::bigint, 1),
      ('550d2716-0911-5ca0-b22d-0962f122b141'::uuid, 'Shopping'::text, 'expense'::text, 'shopping_bag'::text, 4293673082::bigint, 2),
      ('16bbdf54-388e-5082-b632-4abe7a8773c1'::uuid, 'Bills'::text, 'expense'::text, 'receipt_long'::text, 4284246976::bigint, 3),
      ('7c440a81-0d76-5163-8890-92ff70831df6'::uuid, 'Rent'::text, 'expense'::text, 'home'::text, 4287458915::bigint, 4),
      ('85717a44-52a8-585d-a8cb-c3e8062cb096'::uuid, 'Entertainment'::text, 'expense'::text, 'movie'::text, 4289415100::bigint, 5),
      ('562f9f28-18da-58d5-82e4-5097ae92b849'::uuid, 'Health'::text, 'expense'::text, 'health_and_safety'::text, 4284922730::bigint, 6),
      ('d217a286-84c1-59c0-9d10-c46a027cd8d6'::uuid, 'Education'::text, 'expense'::text, 'school'::text, 4280923894::bigint, 7),
      ('b3469e1b-f424-51a7-b265-1e990f16cbfa'::uuid, 'Subscription'::text, 'expense'::text, 'subscriptions'::text, 4286470082::bigint, 8),
      ('986c4b9b-f7b5-5fd6-bfc8-cead65519024'::uuid, 'Other'::text, 'expense'::text, 'category'::text, 4288585374::bigint, 9),
      ('6a2b99ae-221e-58b1-8069-50bcbc511905'::uuid, 'Salary'::text, 'income'::text, 'payments'::text, 4282622023::bigint, 10),
      ('89a6a7e9-5ceb-5f86-b23c-23ab0226792b'::uuid, 'Freelance'::text, 'income'::text, 'work'::text, 4280191205::bigint, 11),
      ('e87b454b-d73d-58e0-8719-0f5eda2491c3'::uuid, 'Business'::text, 'income'::text, 'storefront'::text, 4287505578::bigint, 12),
      ('47463adf-b9b9-593d-8f67-3cdcc3ea8b5d'::uuid, 'Investment'::text, 'income'::text, 'trending_up'::text, 4278225275::bigint, 13),
      ('c57bae0f-1da9-556b-a514-ed899ec0cb09'::uuid, 'Gift'::text, 'income'::text, 'card_giftcard'::text, 4293880832::bigint, 14),
      ('bfffa5c4-adfe-5f36-b466-41157cd729eb'::uuid, 'Other'::text, 'income'::text, 'category'::text, 4288585374::bigint, 15)
  ), enriched as (
    select src.*, jsonb_build_object(
      'name', src.name,
      'type', src.type,
      'iconName', src.icon_name,
      'colorValue', src.color_value,
      'archived', false,
      'isCustom', true,
      'sortOrder', src.sort_order
    ) as meta from src
  )
  insert into public.categories (
    id, user_id, created_at, updated_at, deleted_at, sync_status,
    base_snapshot, field_revisions, base_updated_at,
    name, type, icon_name, color_value, archived, is_custom, sort_order
  )
  select
    e.id, v_user_id, v_now, v_now, null, 'synced',
    pg_temp.seed_snapshot(e.meta), pg_temp.seed_revisions(e.meta, v_now), null,
    e.name, e.type, e.icon_name, e.color_value, false, true, e.sort_order
  from enriched e;

  -- 3/7 transactions: key = seed-test-user:transaction:<01..10>
  with src(id, account_id, category_id, type, amount_cents, note, hours_ago, is_recurring, recurring_rule_id) as (
    values
      ('f01d3616-d669-55b7-92b7-96ac6d34aa0d'::uuid, '06ffeb14-11bc-5e29-9a69-0d35b1a364b5'::text, '6a2b99ae-221e-58b1-8069-50bcbc511905'::text, 'income'::text, 350000::bigint, 'Monthly salary'::text, 48, false, null::text),
      ('2e84dacc-fe31-5850-90a2-b97b1cf0e211'::uuid, 'df5202d8-4f04-558d-9f78-702f108df052'::text, '3e9600f4-48f9-5350-b207-48b19094cdd7'::text, 'expense'::text, 6842::bigint, 'Groceries'::text, 3, false, null::text),
      ('a846dbf6-ae24-5e4d-8ff9-f31bf41da62f'::uuid, 'c9004642-4971-5cd2-b232-613eff725a3d'::text, '3e9600f4-48f9-5350-b207-48b19094cdd7'::text, 'expense'::text, 550::bigint, 'Morning coffee'::text, 22, false, null::text),
      ('386fbf17-7db3-5c4d-a758-f897a4258156'::uuid, 'f2506b72-ff02-55d3-996e-58630c6516e0'::text, '00dcf28d-4e35-5ce3-b3df-83f083c0967f'::text, 'expense'::text, 2450::bigint, 'Train ticket'::text, 64, false, null::text),
      ('2c0c2ef3-af05-56b8-928e-ace5376ba45f'::uuid, '06ffeb14-11bc-5e29-9a69-0d35b1a364b5'::text, '89a6a7e9-5ceb-5f86-b23c-23ab0226792b'::text, 'income'::text, 45000::bigint, 'Logo design'::text, 96, false, null::text),
      ('1d572bcb-e468-5b1d-a3b3-0ce34c259902'::uuid, '06ffeb14-11bc-5e29-9a69-0d35b1a364b5'::text, '16bbdf54-388e-5082-b632-4abe7a8773c1'::text, 'expense'::text, 8900::bigint, 'Electricity bill'::text, 120, false, null::text),
      ('54a3015e-2542-50ee-8eb6-d4e7a8a88994'::uuid, 'f2506b72-ff02-55d3-996e-58630c6516e0'::text, '85717a44-52a8-585d-a8cb-c3e8062cb096'::text, 'expense'::text, 3200::bigint, 'Movie night'::text, 144, false, null::text),
      ('76130742-fa8a-56d1-8b02-1961b79b8372'::uuid, 'df5202d8-4f04-558d-9f78-702f108df052'::text, '562f9f28-18da-58d5-82e4-5097ae92b849'::text, 'expense'::text, 2350::bigint, 'Pharmacy'::text, 168, false, null::text),
      ('b701f943-58ee-53b3-b063-41d4b9bb45a1'::uuid, '06ffeb14-11bc-5e29-9a69-0d35b1a364b5'::text, '7c440a81-0d76-5163-8890-92ff70831df6'::text, 'expense'::text, 120000::bigint, 'Monthly rent'::text, 240, true, '13e84d47-599b-5de9-b03a-1f330f375286'::text),
      ('23ff1eb1-4ed9-5925-8a62-497f35122685'::uuid, '6689364f-7387-5aa5-bc52-d2d6394e1ae6'::text, 'c57bae0f-1da9-556b-a514-ed899ec0cb09'::text, 'income'::text, 5000::bigint, 'Birthday gift'::text, 288, false, null::text)
  ), enriched as (
    select
      src.*,
      v_now - make_interval(hours => src.hours_ago) as occurred_at,
      jsonb_build_object(
        'amountCents', src.amount_cents,
        'type', src.type,
        'categoryId', src.category_id,
        'accountId', src.account_id,
        'note', src.note,
        'occurredAt', to_char(
          (v_now - make_interval(hours => src.hours_ago)) at time zone 'UTC',
          'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'
        ),
        'attachmentPath', null::text,
        'isRecurring', src.is_recurring,
        'recurringRuleId', src.recurring_rule_id
      ) as meta
    from src
  )
  insert into public.transactions (
    id, user_id, created_at, updated_at, deleted_at, sync_status,
    base_snapshot, field_revisions, base_updated_at,
    account_id, category_id, type, amount_cents, note, occurred_at,
    attachment_path, is_recurring, recurring_rule_id
  )
  select
    e.id, v_user_id, v_now, v_now, null, 'synced',
    pg_temp.seed_snapshot(e.meta), pg_temp.seed_revisions(e.meta, v_now), null,
    e.account_id, e.category_id, e.type, e.amount_cents, e.note, e.occurred_at,
    null, e.is_recurring, e.recurring_rule_id
  from enriched e;

  -- 3b/7 transactions: 210 generated sample rows (011..220) for cloud history
  -- pagination. IDs match reset_test_user.py exactly via UUID v5.
  with seq as (
    select n, lpad(n::text, 3, '0') as suffix
    from generate_series(11, 220) as n
  ), src as (
    select
      pg_temp.seed_uuid_v5('seed-test-user:transaction:' || suffix) as id,
      case when n % 7 = 0 then 'income' else 'expense' end as type,
      case when n % 7 = 0 then 12000 + ((n * 977) % 180000)
           else 350 + ((n * 137) % 24500) end as amount_cents,
      case when n % 7 = 0
        then (array['Salary','Freelance','Business','Investment','Gift','Other'])[1 + (n % 6)]
        else (array['Food','Travel','Shopping','Bills','Rent','Entertainment','Health','Education','Subscription','Other'])[1 + (n % 10)]
      end as category_name,
      (array['Cash','Bank Account','Credit Card','Wallet','Savings Account'])[1 + (n % 5)] as account_name,
      case when n % 7 = 0 then 'Sample income #' || suffix
           else 'Sample expense #' || suffix end as note,
      v_now - make_interval(hours => 289 + (n - 11) * 16) as occurred_at
    from seq
  ), enriched as (
    select
      src.*,
      pg_temp.seed_uuid_v5('default-account:' || src.account_name)::text as account_id,
      pg_temp.seed_uuid_v5('default-category:' || src.type || ':' || src.category_name)::text as category_id,
      jsonb_build_object(
        'amountCents', src.amount_cents,
        'type', src.type,
        'categoryId', pg_temp.seed_uuid_v5('default-category:' || src.type || ':' || src.category_name)::text,
        'accountId', pg_temp.seed_uuid_v5('default-account:' || src.account_name)::text,
        'note', src.note,
        'occurredAt', to_char(
          src.occurred_at at time zone 'UTC',
          'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'
        ),
        'attachmentPath', null::text,
        'isRecurring', false,
        'recurringRuleId', null::text
      ) as meta
    from src
  )
  insert into public.transactions (
    id, user_id, created_at, updated_at, deleted_at, sync_status,
    base_snapshot, field_revisions, base_updated_at,
    account_id, category_id, type, amount_cents, note, occurred_at,
    attachment_path, is_recurring, recurring_rule_id
  )
  select
    e.id, v_user_id, v_now, v_now, null, 'synced',
    pg_temp.seed_snapshot(e.meta), pg_temp.seed_revisions(e.meta, v_now), null,
    e.account_id, e.category_id, e.type, e.amount_cents, e.note, e.occurred_at,
    null, false, null
  from enriched e;

  -- 4/7 budgets: key = seed-test-user:budget:current
  with src(id, amount_cents) as (
    values ('a4a987a1-3f14-5659-92e7-50ae5d0c608e'::uuid, 250000::bigint)
  ), enriched as (
    select src.*, jsonb_build_object(
      'monthKey', v_month,
      'amountCents', src.amount_cents
    ) as meta from src
  )
  insert into public.budgets (
    id, user_id, created_at, updated_at, deleted_at, sync_status,
    base_snapshot, field_revisions, base_updated_at,
    month_key, amount_cents
  )
  select
    e.id, v_user_id, v_now, v_now, null, 'synced',
    pg_temp.seed_snapshot(e.meta), pg_temp.seed_revisions(e.meta, v_now), null,
    v_month, e.amount_cents
  from enriched e;

  -- 5/7 category budgets
  with src(id, category_id, amount_cents) as (
    values
      ('1c1ce233-2d02-5246-9302-9a4c93d16540'::uuid, '3e9600f4-48f9-5350-b207-48b19094cdd7'::text, 40000::bigint),
      ('14473378-1f2e-561a-9084-1d7aa570b4e1'::uuid, '16bbdf54-388e-5082-b632-4abe7a8773c1'::text, 30000::bigint)
  ), enriched as (
    select src.*, jsonb_build_object(
      'monthKey', v_month,
      'categoryId', src.category_id,
      'amountCents', src.amount_cents
    ) as meta from src
  )
  insert into public.category_budgets (
    id, user_id, created_at, updated_at, deleted_at, sync_status,
    base_snapshot, field_revisions, base_updated_at,
    month_key, category_id, amount_cents
  )
  select
    e.id, v_user_id, v_now, v_now, null, 'synced',
    pg_temp.seed_snapshot(e.meta), pg_temp.seed_revisions(e.meta, v_now), null,
    v_month, e.category_id, e.amount_cents
  from enriched e;

  -- 6/7 goals: key = seed-test-user:goal:emergency-fund
  with src(id) as (
    values ('2b1d56b6-5a84-5f2b-a4b2-30384040bf5b'::uuid)
  ), enriched as (
    select src.id,
      v_now + interval '180 days' as target_date,
      jsonb_build_object(
        'name', 'Emergency Fund',
        'targetCents', 1000000::bigint,
        'savedCents', 250000::bigint,
        'targetDate', to_char(
          (v_now + interval '180 days') at time zone 'UTC',
          'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'
        ),
        'iconName', 'savings'
      ) as meta
    from src
  )
  insert into public.goals (
    id, user_id, created_at, updated_at, deleted_at, sync_status,
    base_snapshot, field_revisions, base_updated_at,
    name, target_cents, saved_cents, target_date, icon_name
  )
  select
    e.id, v_user_id, v_now, v_now, null, 'synced',
    pg_temp.seed_snapshot(e.meta), pg_temp.seed_revisions(e.meta, v_now), null,
    'Emergency Fund', 1000000, 250000, e.target_date, 'savings'
  from enriched e;

  -- 7/7 recurring rules: key = seed-test-user:recurring-rule:rent
  with src(id) as (
    values ('13e84d47-599b-5de9-b03a-1f330f375286'::uuid)
  ), enriched as (
    select src.id,
      v_now + interval '30 days' as next_run_date,
      jsonb_build_object(
        'name', 'Monthly Rent',
        'type', 'expense',
        'amountCents', 120000::bigint,
        'categoryId', '7c440a81-0d76-5163-8890-92ff70831df6'::text,
        'accountId', '06ffeb14-11bc-5e29-9a69-0d35b1a364b5'::text,
        'note', 'Recurring rent payment',
        'frequency', 'monthly',
        'nextRunDate', to_char(
          (v_now + interval '30 days') at time zone 'UTC',
          'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'
        ),
        'lastCreatedAt', null::text,
        'isActive', true
      ) as meta
    from src
  )
  insert into public.recurring_rules (
    id, user_id, created_at, updated_at, deleted_at, sync_status,
    base_snapshot, field_revisions, base_updated_at,
    name, type, amount_cents, category_id, account_id, note,
    frequency, next_run_date, last_created_at, is_active
  )
  select
    e.id, v_user_id, v_now, v_now, null, 'synced',
    pg_temp.seed_snapshot(e.meta), pg_temp.seed_revisions(e.meta, v_now), null,
    'Monthly Rent', 'expense', 120000,
    '7c440a81-0d76-5163-8890-92ff70831df6',
    '06ffeb14-11bc-5e29-9a69-0d35b1a364b5',
    'Recurring rent payment', 'monthly', e.next_run_date, null, true
  from enriched e;

  drop function if exists pg_temp.seed_snapshot(jsonb);
  drop function if exists pg_temp.seed_revisions(jsonb, timestamptz);
end $$;

commit;
