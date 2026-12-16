-- Low-severity hardening (supabase/lows_hardening.sql, maintenance.sql).
-- Run after supabase_stub.sql + setup_all.sql.
\set ON_ERROR_STOP on
set client_min_messages = notice;

create or replace function pg_temp.check(ok boolean, what text) returns void
language plpgsql as $$
begin
  if ok then raise notice 'PASS  %', what;
  else raise exception 'FAIL  %', what; end if;
end $$;

-- L-2: no TRUNCATE / REFERENCES / TRIGGER for the API roles on any table.
select pg_temp.check(not exists (
  select 1 from information_schema.role_table_grants
  where table_schema = 'public'
    and grantee in ('anon', 'authenticated')
    and privilege_type in ('TRUNCATE', 'REFERENCES', 'TRIGGER')),
  'L-2: API roles cannot truncate, reference or trigger any public table');

-- L-3: the AI provider/model switches are hidden from the API roles.
insert into ai_provider_flags (provider_id, enabled) values ('lowtest', true)
  on conflict do nothing;
set role anon;
do $$ begin
  perform 1 from ai_provider_flags;
  raise exception 'FAIL  L-3: anon read ai_provider_flags';
exception when insufficient_privilege then
  raise notice 'PASS  L-3: anon cannot read ai_provider_flags';
end $$;
reset role;
set role authenticated;
do $$ begin
  perform 1 from ai_model_flags;
  raise exception 'FAIL  L-3: authenticated read ai_model_flags';
exception when insufficient_privilege then
  raise notice 'PASS  L-3: authenticated cannot read ai_model_flags';
end $$;
reset role;

-- L-9: AI-answer reports older than a year go in the daily clean-up.
insert into auth.users (id, email) values ('1a000000-0000-0000-0000-00000000000a', 'r@lows.test');
insert into ai_reports (user_id, reason, answer, created_at) values
  ('1a000000-0000-0000-0000-00000000000a', 'other', 'old', now() - interval '400 days'),
  ('1a000000-0000-0000-0000-00000000000a', 'other', 'new', now() - interval '10 days');
select pg_temp.check((select (purge_old_rows() ->> 'ai_reports')::int) = 1,
  'L-9: purge removes the year-old report');
select pg_temp.check((select count(*) from ai_reports
  where user_id = '1a000000-0000-0000-0000-00000000000a') = 1,
  'L-9: recent report kept');
