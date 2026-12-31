-- =====================================================================
-- CORNERWORK v9: database update for periods in the weight plan
-- GOAL: remember which kind of cycle someone has, so the app knows
--       whether it can use her period dates at all.
--
-- It only adds one empty column. Everything already logged stays as it is.
--
-- HOW TO USE: Supabase > SQL Editor > New query > paste > Run. Once.
-- Run it BEFORE the new app version goes live. The old app keeps working with it.
-- =====================================================================
alter table athlete_profile
  add column cycle_type text check (cycle_type in (
    'periods',    -- gets periods, regular or not
    'bleed',      -- birth control, with a monthly bleed
    'no_bleed',   -- birth control, no bleed
    'none',       -- doesn't get periods
    'private'     -- would rather not say
  ));             -- empty = not asked yet
