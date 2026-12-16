-- Daily snapshots kept by plan, and the size of a cloud copy
-- (supabase/snapshot_retention.sql). Run after supabase_stub.sql + setup_all.sql.
\set ON_ERROR_STOP on
set client_min_messages = notice;

create or replace function pg_temp.check(ok boolean, what text) returns void
language plpgsql as $$
begin
  if ok then raise notice 'PASS  %', what;
  else raise exception 'FAIL  %', what; end if;
end $$;

insert into auth.users (id, email, created_at, email_confirmed_at) values
  ('5a000000-0000-0000-0000-00000000000f', 'free@snap.test', now() - interval '60 days', now()),
  ('5a000000-0000-0000-0000-00000000000b', 'pro@snap.test',  now() - interval '60 days', now()),
  ('5a000000-0000-0000-0000-00000000000c', 'trial@snap.test', now() - interval '60 days', now());
insert into ai_entitlements (user_id, plan) values ('5a000000-0000-0000-0000-00000000000b', 'pro');
insert into ai_entitlements (user_id, plan, trial_plan, trial_expires_at)
  values ('5a000000-0000-0000-0000-00000000000c', 'free', 'pro', now() + interval '5 days');

-- Five old snapshots each (written as the owner, as the old trigger kept seven).
insert into user_backup_snapshots (user_id, day, data)
select u, current_date - d, jsonb_build_object('d', d)
from unnest(array['5a000000-0000-0000-0000-00000000000f',
                  '5a000000-0000-0000-0000-00000000000b',
                  '5a000000-0000-0000-0000-00000000000c']::uuid[]) as u,
     generate_series(10, 14) as d;

select pg_temp.check(public.trim_all_snapshots() = 4 + 2 + 2, 'the daily clean-up removes what is over each plan');
select pg_temp.check((select count(*) from user_backup_snapshots where user_id = '5a000000-0000-0000-0000-00000000000f') = 1
  and (select day from user_backup_snapshots where user_id = '5a000000-0000-0000-0000-00000000000f') = current_date - 10,
  'FREE keeps its newest snapshot, however old');
select pg_temp.check((select count(*) from user_backup_snapshots where user_id = '5a000000-0000-0000-0000-00000000000b') = 3,
  'PRO keeps three');
select pg_temp.check((select count(*) from user_backup_snapshots where user_id = '5a000000-0000-0000-0000-00000000000c') = 3,
  'the PRO trial keeps three');
select pg_temp.check(public.trim_all_snapshots() = 0, 'running it again removes nothing');

-- A change today: today's snapshot is taken, and FREE still keeps one.
insert into user_backups (user_id, data) values ('5a000000-0000-0000-0000-00000000000f', '{"v":1}');
update user_backups set data = '{"v":2}' where user_id = '5a000000-0000-0000-0000-00000000000f';
select pg_temp.check((select count(*) from user_backup_snapshots where user_id = '5a000000-0000-0000-0000-00000000000f') = 1
  and (select data from user_backup_snapshots where user_id = '5a000000-0000-0000-0000-00000000000f') = '{"v":1}',
  'FREE: the newest snapshot is the account as it was before today''s first change');
select pg_temp.check((select data from user_backups where user_id = '5a000000-0000-0000-0000-00000000000f') = '{"v":2}',
  'the cloud copy itself is untouched');

-- Size of a cloud copy: 5 MB.
set role authenticated;
select set_config('request.jwt.claim.sub', '5a000000-0000-0000-0000-00000000000b', false);
do $$
begin
  begin
    insert into user_backups (user_id, data)
      values (auth.uid(), jsonb_build_object('x', (select string_agg(md5(i::text), '') from generate_series(1, 200000) i)));
    raise exception 'FAIL  a 6 MB cloud copy is refused';
  exception when check_violation then
    raise notice 'PASS  a 6 MB cloud copy is refused';
  end;
end $$;
insert into user_backups (user_id, data)
  values (auth.uid(), jsonb_build_object('x', (select string_agg(md5(i::text), '') from generate_series(1, 120000) i)));
reset role;
select pg_temp.check((select count(*) from user_backups where user_id = '5a000000-0000-0000-0000-00000000000b') = 1,
  'a 4 MB cloud copy of an established account is accepted');

select 'snapshot_retention_test: ok' as result;
