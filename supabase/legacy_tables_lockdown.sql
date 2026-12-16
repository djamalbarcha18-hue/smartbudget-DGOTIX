-- ============================================================================
-- SmartBudget — lock the unused first-design tables (run after schema.sql;
-- safe to re-run). Security audit 2026-12, finding H-1.
-- ----------------------------------------------------------------------------
-- schema.sql created per-table ledgers (transactions, categories, budgets,
-- goals, debts, zakat_records, ...) from the first design. The app never used
-- them: the financial data lives on the device and syncs through
-- user_backups (cloud_backup.sql, sync.sql), which has size limits. These
-- tables, though, kept an owner policy FOR ALL, so any signed-in account
-- could write rows of any size into them through the API, with no limit, and
-- fill the database (on the free plan the whole project then stops writing,
-- for every user).
--
-- Clients may no longer insert, update, delete or truncate them. Reading
-- stays limited to one's own rows, as before. Nothing is dropped: no row is
-- lost, and the tables can be reopened if the app ever uses them (with size
-- limits then).
-- ============================================================================

do $$
declare t text;
begin
  foreach t in array array[
    'categories','payment_methods','transactions','budgets','goals',
    'goal_allocations','debts','zakat_records','financial_health_snapshots'
  ] loop
    -- The FOR ALL policy from schema.sql becomes read-only.
    execute format('drop policy if exists %1$s_owner on public.%1$s;', t);
    execute format('drop policy if exists %1$s_owner_read on public.%1$s;', t);
    execute format(
      'create policy %1$s_owner_read on public.%1$s for select
         using (user_id = auth.uid());', t);
    execute format(
      'revoke insert, update, delete, truncate on public.%1$s from anon, authenticated;', t);
  end loop;
end $$;

-- Reference tables: read-only for clients (rates are refreshed server-side).
revoke insert, update, delete, truncate on public.currencies from anon, authenticated;
revoke insert, update, delete, truncate on public.exchange_rates from anon, authenticated;
