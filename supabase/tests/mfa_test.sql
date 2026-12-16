-- Two-step verification at the database (supabase/mfa.sql).
-- Run after supabase_stub.sql + setup_all.sql.
\set ON_ERROR_STOP on
set client_min_messages = notice;

create or replace function pg_temp.check(ok boolean, what text) returns void
language plpgsql as $$
begin
  if ok then raise notice 'PASS  %', what;
  else raise exception 'FAIL  %', what; end if;
end $$;

-- A: authenticator on. B: none. C: authenticator added but never verified.
insert into auth.users (id, email) values
  ('3f000000-0000-0000-0000-00000000000a', 'a@mfa.test'),
  ('3f000000-0000-0000-0000-00000000000b', 'b@mfa.test'),
  ('3f000000-0000-0000-0000-00000000000c', 'c@mfa.test');
insert into auth.mfa_factors (user_id, status) values
  ('3f000000-0000-0000-0000-00000000000a', 'verified'),
  ('3f000000-0000-0000-0000-00000000000c', 'unverified');
insert into user_backups (user_id, data) values
  ('3f000000-0000-0000-0000-00000000000a', '{"x":1}'),
  ('3f000000-0000-0000-0000-00000000000b', '{"x":1}'),
  ('3f000000-0000-0000-0000-00000000000c', '{"x":1}');

select pg_temp.check(
  (select count(*) from pg_policies where schemaname = 'public'
     and policyname = 'mfa_required' and permissive = 'RESTRICTIVE') >= 10,
  'Restrictive mfa_required policy on the user tables');
select pg_temp.check(
  not exists (select 1 from pg_policies where policyname = 'mfa_required'
     and tablename in ('currencies', 'exchange_rates', 'ai_provider_flags', 'ai_model_flags')),
  'Shared reference tables untouched');

set role authenticated;

-- A, password only (aal1): nothing of its own, and can't write.
select set_config('request.jwt.claim.sub', '3f000000-0000-0000-0000-00000000000a', false);
select set_config('request.jwt.claim.aal', 'aal1', false);
select pg_temp.check((select count(*) from user_backups) = 0,
  'Authenticator on, code not given (aal1): own backup hidden');
update user_backups set data = '{"x":2}';
select pg_temp.check((select count(*) from user_backups) = 0,
  'aal1: update reaches nothing');
do $$ begin
  -- (A's row exists: were RLS to let it through, a duplicate-key error
  -- would surface instead and fail the test.)
  insert into user_backups (user_id, data)
    values ('3f000000-0000-0000-0000-00000000000a', '{}');
  raise exception 'FAIL  aal1 insert went through';
exception when insufficient_privilege then
  raise notice 'PASS  aal1: insert refused';
end $$;

-- A after the code (aal2): back to normal.
select set_config('request.jwt.claim.aal', 'aal2', false);
select pg_temp.check((select count(*) from user_backups) = 1,
  'After the code (aal2): own backup visible');
select pg_temp.check((select count(*) from user_backups
  where user_id <> '3f000000-0000-0000-0000-00000000000a') = 0,
  'aal2 does not widen access to others');

-- B (no authenticator) at aal1: unchanged.
select set_config('request.jwt.claim.sub', '3f000000-0000-0000-0000-00000000000b', false);
select set_config('request.jwt.claim.aal', 'aal1', false);
select pg_temp.check((select count(*) from user_backups) = 1,
  'No authenticator: aal1 works as before');
update user_backups set data = '{"x":3}';
select pg_temp.check((select data->>'x' from user_backups) = '3',
  'No authenticator: aal1 can still write');

-- C (setup never finished) at aal1: unchanged.
select set_config('request.jwt.claim.sub', '3f000000-0000-0000-0000-00000000000c', false);
select pg_temp.check((select count(*) from user_backups) = 1,
  'Unfinished setup does not lock the account');

reset role;
