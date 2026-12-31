-- =====================================================================
-- CORNERWORK v6: database update
-- GOAL: log a period once when it starts and once when it ends,
-- instead of answering "period today?" every morning.
--   1. periods                -> one row per period: first day, last day
--   2. daily_checkins         -> moods as a list, and "that's everything I ate"
--   3. athlete_profile        -> daily goals, height, birth year and starting weight
--   4. camps, training        -> kickboxing as its own sport, recovery as its own type,
--                                and the athlete's choice of a faster pace
--
-- HOW TO USE: Supabase > SQL Editor > New query > paste > Run. Once.
-- Run schema_v5.sql first. It doesn't depend on schema_v4.sql.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. PERIODS
-- Flow on a single day still lives in daily_checkins.period_flow.
-- ---------------------------------------------------------------------
create table periods (
  id               bigint generated always as identity primary key,
  user_id          uuid not null default auth.uid() references auth.users(id) on delete cascade,
  start_date       date not null,
  end_date         date,          -- empty = still going
  still_going_on   date,          -- the last day she told us it was still going
  created_at       timestamptz not null default now(),
  check (end_date is null or end_date >= start_date)
);

-- Same locked-drawer rule as every other table
alter table periods enable row level security;
create policy "own periods" on periods for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
grant select, insert, update, delete on periods to authenticated;

-- Only one period can be open at a time, even if she taps twice
create unique index one_open_period on periods (user_id) where end_date is null;

-- ---------------------------------------------------------------------
-- 2. DAILY CHECK-INS: new columns
-- The old 1-5 "mood" rating stays, so nothing already logged is lost.
-- food_complete tells "ate very little" apart from "forgot to log the rest".
-- ---------------------------------------------------------------------
alter table daily_checkins
  add column moods          text[] default '{}',
  add column food_complete  boolean not null default false;

-- ---------------------------------------------------------------------
-- 3. ATHLETE PROFILE: goals and what the resting-energy estimate needs
-- Birth year instead of age, so it never goes out of date.
-- ---------------------------------------------------------------------
alter table athlete_profile
  add column kcal_goal         integer      check (kcal_goal between 800 and 10000),
  add column protein_goal_g    integer      check (protein_goal_g between 0 and 500),
  add column sleep_goal_hours  numeric(3,1) not null default 8 check (sleep_goal_hours between 7 and 12),
  add column height_cm         numeric(4,1) check (height_cm between 120 and 220),
  add column birth_year        smallint     check (birth_year between 1920 and 2100),
  add column start_weight_kg   numeric(5,2) check (start_weight_kg between 30 and 200),   -- her weight when she joined
  add column hide_calories     boolean      not null default false;

-- ---------------------------------------------------------------------
-- 4. KICKBOXING
-- The database only accepts sports on its list, so swap the old list for a longer one.
-- ---------------------------------------------------------------------
alter table camps
  drop constraint if exists camps_sport_check,
  add  constraint camps_sport_check check (sport in ('muay_thai', 'kickboxing', 'boxing', 'mma', 'bjj'));
alter table training_sessions
  drop constraint if exists training_sessions_sport_check,
  add  constraint training_sessions_sport_check check (sport in ('muay_thai', 'kickboxing', 'boxing', 'mma', 'bjj'));

-- ---------------------------------------------------------------------
-- 5. RECOVERY
-- Full rest or something light, like yoga or a walk. Saved as a session, with
-- the kind in "components", e.g. {full_rest} or {active,yoga}.
-- The app never counts it as a training day.
-- ---------------------------------------------------------------------
alter table training_sessions
  drop constraint if exists training_sessions_category_check,
  add  constraint training_sessions_category_check check (category in ('combat', 'run', 'strength', 'recovery', 'other'));

-- ---------------------------------------------------------------------
-- 6. A FASTER PACE, IF SHE CHOOSES IT
-- Up to 1% of body weight a week is the default. True means she read what 1 to 1.5% can cost and chose it.
-- ---------------------------------------------------------------------
alter table camps add column faster_pace boolean not null default false;
