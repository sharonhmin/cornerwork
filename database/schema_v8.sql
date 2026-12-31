-- =====================================================================
-- CORNERWORK v8: database update for the new Food log
-- GOAL:
--   1. Save carbs and fat next to calories and protein
--   2. Remember a meal's ingredients, so it can be changed later
--   3. Remember which meal a saved meal usually is, like breakfast
--
-- It only adds empty columns. Everything already logged stays as it is.
-- An empty box means "not known", which is not the same as 0.
--
-- HOW TO USE: Supabase > SQL Editor > New query > paste > Run. Once.
-- Run it BEFORE the new app version goes live. The old app keeps working with it.
-- It doesn't need v7 to be run first.
-- =====================================================================
begin;   -- all or nothing

alter table food_entries
  add column carbs_g     numeric(6,1) check (carbs_g between 0 and 1000),
  add column fat_g       numeric(6,1) check (fat_g between 0 and 1000),
  add column ingredients jsonb check (jsonb_typeof(ingredients) = 'array');

-- Saved meals ("My Meals" in the app)
alter table food_favorites
  add column carbs_g     numeric(6,1) check (carbs_g between 0 and 1000),
  add column fat_g       numeric(6,1) check (fat_g between 0 and 1000),
  add column ingredients jsonb check (jsonb_typeof(ingredients) = 'array'),
  add column meal        text check (meal in ('breakfast', 'lunch', 'dinner', 'snack'));

commit;

-- Shows how many entries you have, to compare with the app. Nothing should be missing.
select 'food entries' as what, count(*) from food_entries
union all select 'saved meals', count(*) from food_favorites;
