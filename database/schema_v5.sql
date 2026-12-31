-- =====================================================================
-- CORNERWORK v5: database update
-- GOAL: remember the athlete's weight class even when she has no camp,
-- so the app can help her stay close to it between fights.
--
-- HOW TO USE: Supabase > SQL Editor > New query > paste > Run. Once.
-- It doesn't depend on schema_v4.sql, so either can be run first.
-- =====================================================================

-- One row per athlete. Think of it as the label on the front of her folder.
create table athlete_profile (
  user_id         uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  class_limit_kg  numeric(5,2) check (class_limit_kg between 30 and 200),
  updated_at      timestamptz not null default now()
);

-- Same locked-drawer rule as every other table
alter table athlete_profile enable row level security;
create policy "own profile" on athlete_profile for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
grant select, insert, update, delete on athlete_profile to authenticated;
