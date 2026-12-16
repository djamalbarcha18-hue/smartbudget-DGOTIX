-- ============================================================================
-- SmartBudget — lighter cloud copies (run after backup_snapshots.sql,
-- launch_offers.sql and maintenance.sql; safe to re-run). Security audit
-- 2026-12, finding M-4.
-- ----------------------------------------------------------------------------
-- Every signed-in account keeps one cloud copy (the sync document, which is
-- also its backup: a new or reset phone gets everything back) plus daily
-- snapshots of it. Seven snapshots of up to 10 MB each let one account take
-- about 80 MB, enough for a handful of accounts to fill the free plan.
--   1. Snapshots by plan: the newest ONE on FREE (the account as it was the
--      day before), the newest THREE on PRO and during the PRO trial. The
--      newest are always kept, however old: an account that stops using the
--      app keeps its last snapshot(s), and never more.
--   2. The daily clean-up applies it to every account (a PRO that went back
--      to FREE keeps only its newest one from then on).
--   3. A cloud copy is at most 5 MB (was 10 MB): a heavy user's whole
--      history is about 2 MB. A new account's first week: 1 MB (was 2 MB).
-- Nothing here touches the cloud copy itself: no one's data is lost.
-- ============================================================================

-- How many daily snapshots an account keeps.
create or replace function public.snapshot_keep(p_user uuid) returns int
language sql stable security definer set search_path = public, pg_temp as $$
  select case
    when exists (
      select 1 from ai_entitlements e
      where e.user_id = p_user
        and (e.plan = 'pro'
             or (e.trial_plan = 'pro' and e.trial_expires_at > now())))
    then 3 else 1 end;
$$;
revoke all on function public.snapshot_keep(uuid) from public, anon, authenticated;

-- Keeps only the account's newest [snapshot_keep] snapshots.
create or replace function public.trim_snapshots(p_user uuid) returns int
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  n int;
begin
  delete from public.user_backup_snapshots s
   where s.user_id = p_user
     and s.day not in (
       select day from public.user_backup_snapshots
        where user_id = p_user
        order by day desc
        limit public.snapshot_keep(p_user));
  get diagnostics n = row_count;
  return n;
end $$;
revoke all on function public.trim_snapshots(uuid) from public, anon, authenticated;

-- The day's snapshot, as before, then the account trimmed to its plan.
create or replace function public.snapshot_user_backup()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  today date := (now() at time zone 'utc')::date;
begin
  if not exists (select 1 from public.user_backup_snapshots
                  where user_id = old.user_id and day = today) then
    insert into public.user_backup_snapshots (user_id, day, data, version)
    values (old.user_id, today, old.data, old.version)
    on conflict (user_id, day) do nothing;
    perform public.trim_snapshots(old.user_id);
  end if;
  return new;
end
$$;
revoke all on function public.snapshot_user_backup() from public, anon, authenticated;

-- Every account, once a day (with the other retention, below): returns how
-- many snapshots were removed.
create or replace function public.trim_all_snapshots() returns int
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  u uuid;
  n int := 0;
begin
  for u in
    select user_id from public.user_backup_snapshots
     group by user_id having count(*) > 1
  loop
    n := n + public.trim_snapshots(u);
  end loop;
  return n;
end $$;
revoke all on function public.trim_all_snapshots() from public, anon, authenticated;
grant execute on function public.trim_all_snapshots() to service_role;

-- Daily at 03:27 UTC, when pg_cron is available (after purge-old-rows).
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.unschedule(jobid) from cron.job where jobname = 'trim-snapshots';
    perform cron.schedule('trim-snapshots', '27 3 * * *',
      'select public.trim_all_snapshots()');
  end if;
exception when others then
  raise notice 'pg_cron not scheduled: %', sqlerrm;
end $$;

-- Applied once now, so the space comes back today.
select public.trim_all_snapshots();

-- ---- 3. Smaller cloud copies ------------------------------------------------
-- NOT VALID: a copy already larger is left alone; its next write must fit.
alter table public.user_backups drop constraint if exists user_backups_size;
alter table public.user_backups
  add constraint user_backups_size
  check (pg_column_size(data) <= 5242880) not valid;

create or replace function public.user_backups_new_account_size()
returns trigger language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if pg_column_size(new.data) > 1024 * 1024 and exists (
       select 1 from auth.users
       where id = new.user_id and created_at > now() - interval '7 days') then
    raise exception 'backup too large for a new account' using errcode = '54000';
  end if;
  return new;
end $$;
revoke all on function public.user_backups_new_account_size() from public, anon, authenticated;
