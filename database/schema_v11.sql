-- =====================================================================
-- CORNERWORK v11: database update for AI food estimates
-- GOAL:
--   1. Remember who turned AI estimates on. Everyone starts with them off.
--   2. Count each person's estimates, so one phone can't use up the budget.
--
-- It only adds one column and one empty table. Everything already logged
-- stays as it is.
--
-- HOW TO USE: Supabase > SQL Editor > New query > paste > Run. Once.
-- Run it BEFORE the new app version goes live. The old app keeps working with it.
-- =====================================================================
begin;   -- all or nothing

-- ---------------------------------------------------------------------
-- 1. THE SWITCH
-- ---------------------------------------------------------------------
alter table athlete_profile add column ai_on boolean not null default false;

-- ---------------------------------------------------------------------
-- 2. THE COUNTER: one row per person per day
-- People can see their own count but not change it. Only use_ai_turn() can.
-- ---------------------------------------------------------------------
create table ai_usage (
  id       bigint generated always as identity primary key,
  user_id  uuid not null references auth.users(id) on delete cascade,
  date     date not null,
  used     integer not null default 1,
  unique (user_id, date)
);
alter table ai_usage enable row level security;
create policy "own ai usage: read" on ai_usage for select using (auth.uid() = user_id);
revoke all on ai_usage from anon, authenticated;
grant select on ai_usage to authenticated;

-- ---------------------------------------------------------------------
-- 3. TAKE A TURN
-- Like a punch card: it answers "ok" and punches once, "off" if this person
-- hasn't turned AI on, or "limit" if today's card is full.
-- It takes no name: it only ever counts for whoever is signed in.
-- To change the daily limit, change the 20 and run this part again.
-- ---------------------------------------------------------------------
create or replace function use_ai_turn() returns text
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if not exists (select 1 from public.athlete_profile where user_id = me and ai_on) then
    return 'off';
  end if;
  insert into public.ai_usage as card (user_id, date) values (me, current_date)
    on conflict (user_id, date) do update set used = card.used + 1 where card.used < 20;
  return case when found then 'ok' else 'limit' end;
end $$;

-- Only signed-in people can use it
revoke all on function use_ai_turn() from public, anon;
grant execute on function use_ai_turn() to authenticated;

commit;
