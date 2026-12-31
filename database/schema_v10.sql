-- =====================================================================
-- CORNERWORK v10: database update for feedback
-- GOAL: a suggestion box inside the app. Testers drop notes in, and only
--       Sharon can read them all.
--
-- It only adds one empty table. Everything already logged stays as it is.
--
-- HOW TO USE: Supabase > SQL Editor > New query > paste > Run. Once.
-- Run it BEFORE the new app version goes live. The old app keeps working with it.
-- TO READ THE FEEDBACK: Supabase > Table Editor > feedback.
-- =====================================================================
begin;   -- all or nothing

create table feedback (
  id          bigint generated always as identity primary key,
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  kind        text not null check (kind in ('problem', 'idea', 'other')),
  message     text not null check (length(message) between 1 and 2000),
  phone       text check (length(phone) <= 400),   -- phone and browser type, to help find a problem
  created_at  timestamptz not null default now()
);

-- Same locked-drawer rule as every other table: you see only what you sent.
-- There is no rule for changing or deleting, so a sent note stays as it was
-- until the account is erased.
alter table feedback enable row level security;
create policy "own feedback: read" on feedback for select using (auth.uid() = user_id);
create policy "own feedback: send" on feedback for insert with check (auth.uid() = user_id);
grant select, insert on feedback to authenticated;

commit;
