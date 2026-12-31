-- =====================================================================
-- CORNERWORK v7: database update for testers
-- GOAL:
--   1. Remember when someone agreed to the data notice
--   2. Let someone erase their own account and everything in it
--
-- HOW TO USE: Supabase > SQL Editor > New query > paste > Run. Once.
-- Run it BEFORE the new app version goes live. The old app keeps working with it.
-- =====================================================================
begin;   -- all or nothing

-- ---------------------------------------------------------------------
-- 1. THE AGREEMENT
-- Empty = hasn't agreed yet, so the app asks first.
-- The version says which notice was agreed to, in case the notice changes.
-- ---------------------------------------------------------------------
alter table athlete_profile
  add column agreed_at      timestamptz,
  add column agreed_version smallint;

-- ---------------------------------------------------------------------
-- 2. ERASE MY ACCOUNT
-- Every table is tied to the account ("on delete cascade"). So removing the
-- account removes everything in it, like throwing out a folder with its papers.
-- It takes no name or id: it can only ever erase whoever is signed in.
-- "security definer" lends the app the permission to remove an account,
-- which it doesn't have by itself.
-- ---------------------------------------------------------------------
create function erase_my_account() returns void
language sql security definer set search_path = ''
as $$ delete from auth.users where id = (select auth.uid()) $$;

-- Only signed-in people can use it
revoke all on function erase_my_account() from public, anon;
grant execute on function erase_my_account() to authenticated;

commit;
