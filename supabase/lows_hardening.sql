-- ============================================================================
-- Low-severity hardening (security audit L-2, L-3). Safe to run again.
-- Changes nothing the app uses.
-- ============================================================================

-- L-2: the API roles never truncate a table, add foreign keys to it or put
-- triggers on it. Row security doesn't cover TRUNCATE, so it is taken away
-- outright on every public table (reading and writing stay under RLS).
do $$
declare
  t text;
begin
  for t in
    select c.relname from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind in ('r', 'p')
  loop
    execute format(
      'revoke truncate, references, trigger on public.%I from anon, authenticated', t);
  end loop;
end $$;

-- ...and on tables made later by the same owner.
alter default privileges in schema public
  revoke truncate, references, trigger on tables from anon, authenticated;

-- L-3: which AI providers and models are switched on is read only by the
-- server (service role). The app never reads it; nobody else needs to.
drop policy if exists ai_provider_flags_read on public.ai_provider_flags;
drop policy if exists ai_model_flags_read on public.ai_model_flags;
revoke all on public.ai_provider_flags from anon, authenticated;
revoke all on public.ai_model_flags from anon, authenticated;
