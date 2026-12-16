-- ============================================================================
-- Two-step verification (security audit M-3). Safe to run again.
--
-- An account that has turned on an authenticator app must finish the code
-- step before its data opens: a session signed in with the password only
-- (aal1) sees and changes none of its rows; after the code (aal2) all is as
-- before. Accounts without an authenticator are not affected at all.
--
-- Done with one RESTRICTIVE policy per user table, added to (never replacing)
-- the owner policies. The check runs once per query (initplan): one indexed
-- look-up in auth.mfa_factors, so it costs nothing noticeable.
-- The edge functions check the same thing (functions/_shared/auth.ts).
-- ============================================================================

create or replace function public.mfa_ok()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(auth.jwt() ->> 'aal', 'aal1') = 'aal2'
      or not exists (
        select 1 from auth.mfa_factors f
        where f.user_id = auth.uid() and f.status = 'verified'
      );
$$;

revoke all on function public.mfa_ok() from public;
grant execute on function public.mfa_ok() to authenticated;

-- Every public table with row security that holds a user's rows (a user_id
-- column), plus profiles (keyed by id). Shared reference tables (currencies,
-- exchange rates, flags) are left as they are.
do $$
declare
  t text;
begin
  for t in
    select c.relname
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relkind = 'r'
      and c.relrowsecurity
      and (
        c.relname = 'profiles'
        or exists (select 1 from pg_attribute a
                   where a.attrelid = c.oid and a.attname = 'user_id'
                     and not a.attisdropped)
      )
  loop
    execute format('drop policy if exists mfa_required on public.%I', t);
    execute format(
      'create policy mfa_required on public.%I as restrictive for all '
      'to authenticated using ((select public.mfa_ok())) '
      'with check ((select public.mfa_ok()))', t);
  end loop;
end $$;
