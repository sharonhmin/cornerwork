# Onward

Called CornerWork until 2026-12-31. The repo, folder and database files keep the old name on purpose.

A phone-first tracking app for female combat-sport athletes: weight, menstrual cycle, food, training and recovery in one place. Built by Sharon (Muay Thai athlete, MSBA student) using herself as the first tester, with a small group of female fighters (Muay Thai, MMA, BJJ, boxing) to follow.

## The problem it solves

- Weight cuts meant juggling a spreadsheet, Cronometer and a food scale. Too much switching. Everything relevant belongs in one place.
- Hormonal fluctuation swings morning weight by up to ~2.3 kg (5 lb). Generic apps treat every weigh-in as truth.
- Research on women in combat sports is thin, so the tool learns from each athlete's own data (n-of-1), with research as guardrails only.

## Long-term goals

1. **Weigh-in forecast**: true weight trend with cycle-driven water stripped out, and a likely range for weigh-in day.
2. **Today's call**: push / train normally / back off, from cycle phase, sleep, subjective check-in, training load and how deep into a cut the athlete is. Always show the reasons.
3. **Guardrail**: flag signs of under-fueling (weight dropping fast while sleep, HRV and energy fall; cycles becoming irregular during a cut).

## Stack

- `index.html`: the whole app in one file (HTML, CSS, vanilla JavaScript). No build step, no framework.
- Supabase (project `wptlcuzhskngjhvmbqzx`): Postgres + email magic-link auth. Row Level Security on every table: each athlete only sees her own rows.
- Hosted on GitHub Pages: https://sharonhmin.github.io/cornerwork/
- `supabase/functions/food/index.ts`: Edge Function with three jobs: `search` (the full USDA database), `meal` (Claude Haiku estimates a photo or description) and `label` (Claude Haiku copies a nutrition label). Needs the secrets `ANTHROPIC_API_KEY` and `FDC_API_KEY`. It refuses anyone who isn't signed in, and saves nothing. Changing it means deploying it again in Supabase; a git push doesn't do that.

## Database (see `database/`)

Run in order in the Supabase SQL Editor: `schema.sql`, `schema_v2.sql`, `schema_v3.sql`. The current app also needs `schema_v5.sql` (class limit outside camps) `schema_v6.sql` (periods, goals, recovery sessions) `schema_v7.sql` (data agreement, erase my account) `schema_v8.sql` (carbs, fat, meal ingredients) `schema_v9.sql` (cycle type) `schema_v10.sql` (feedback) and `schema_v11.sql` (AI switch and daily count). **New changes go in a new numbered file** and must be run by hand in Supabase. Never edit a file that has already been run.

- `daily_checkins`: one row per athlete per day (unique `user_id, date`). Weight in kg, sleep hours, period flow, symptoms, six 1-5 ratings where **1 = bad, 5 = good for every scale**.
- `training_sessions`: one row per session. `category` (combat/run/strength/other), `sport`, `components` (text array), sparring intensity, run fields, `minutes`, `rpe` (0-10), `performance` (worse/expected/better: the answer key for readiness calls).
- `food_entries` (what was eaten) and `food_favorites` (called "My Meals" in the app): calories, protein, carbs, fat, and `ingredients`, a list where each food keeps its amount, unit and numbers per 100 g. `source` records favorite / ai / manual. An empty number means not known, never 0: a day with unknown calories is left out of the fuel check.
- `ai_usage`: how many AI estimates each person used per day. Only `use_ai_turn()` can add to it: 20 a day, and only when `athlete_profile.ai_on` is true.
- `camps`: one fight preparation each. Off-season (no camp) is a normal state.
- `periods`: one row per period, first day to last day.
- `feedback`: one row per note sent from Settings > Send Feedback. Sharon reads them in Supabase's Table Editor.
- `athlete_profile`: one row per athlete: class limit, daily goals, height, birth year, starting weight.

## Decisions already made (don't undo without discussing)

- **Store kg and km in the database.** Convert for display based on the athlete's unit setting.
- **Log period flow, not cycle day.** Cycle day is calculated. Don't predict from a fixed cycle length: cycles vary with stress, nutrition and training.
- **Training runs on a recurring weekly schedule** (Dec 2026). The athlete sets it once and only logs what was out of the ordinary: a very tough session, a PR, a change. This replaces logging every session in full, so don't rely on an effort score for each one.
- **Planned sessions count as done** unless she skips them. "Time off" pauses the schedule until a date she picks.
- **Strength sessions record exercise, sets, reps and weight**, filled in from last time.
- **Sessions are logged whole** when they are logged, with component tags, not drill by drill.
- **Session parts share one internal list**; each sport shows its own labels (e.g. `pads` shows as "Mitts" in boxing, `sparring` as "Rolling" in BJJ).
- **Food logging**: a usual meal is set up once from its ingredients, then logged in one tap; it can be changed for one day, or swapped to another brand at the same weight. Manual entry takes ingredients or just the numbers. All four macros are shown the same size, with no goal or "left" for carbs and fat. The food list in STEP 10 is from USDA Standard Reference 28 (public domain). The full USDA database is searched only when someone taps the button. AI (photo, label, description) is off until each person turns it on, and every estimate is checked before it is logged. When AI recognises a food on the list, the list's numbers are used. Consistency matters more than precision: later, logged intake plus the weight trend will estimate real maintenance.
- **Daily goals** (calories, protein, sleep) are saved in `athlete_profile`. Only units are remembered on the phone.
- **Recovery sessions never count as training days.**
- **Pace**: up to 1% a week is the default. The athlete can choose 1 to 1.5%. Above that is refused, and so is any weight below 18.5 kg per square metre of height.
- **First question to answer** (Dec 2026): "Can I make this weight safely by this date?" It comes before the forecast and today's call.
- **The weight check answers On track, Tight or Not safely**, with a likely range and the reason. It uses the 7-day average, her recent pace and a water buffer for the cycle: 0.5 kg, or 0.8 kg when a period may be close to weigh-in (`waterBuffer()` in STEP 13B). The next period is always a range of days from her shortest and longest recent cycles.
- **Refuse extreme plans, and always offer a safer one** (see `docs/adr/0001-refuse-unsafe-plans.md`).
- **Fight-week cuts are recorded, not coached, for now.** Coaching is a later goal.
- **Between camps matters too**: help the athlete stay within 5% above her class limit.
- **Judge weight by the 7-day average**, never one weigh-in. Above the holding range, give a calm nudge (such as eating more protein), not an alarm.
- **Training volume is part of the plan**: usually 4-5 days a week between camps, 5-6 in camp.
- **Long cuts have two stages**: getting into range (up to 0.7% a week, no match needed), then the gradual cut once a match is confirmed.
- **Suggest a calorie range and protein goal**, never below what the body needs at rest. Keep food steady from day to day; adjust it when the training mode changes (see `docs/adr/0002-energy-from-food-and-weight-not-the-watch.md`).
- **"Fewer numbers" mode** anyone can turn on without saying why: hides calories and daily weights. No streaks or red food warnings for anyone. Have an eating disorder specialist check it before testers use it.
- **Under-fueling warning** needs two signs together: over 1% a week lost for two weeks, a week of low energy or poor sleep, or over 35 days without a period (skipped when birth control or her usual cycle explains it). Suggest seeing a doctor or dietitian; never diagnose.
- **"Today's call" (goal 2) is on hold**: it needs an effort score for every session, which we chose not to ask for.
- **Privacy for testers**: invite-only sign-up, buttons to download and delete their data, AI food estimates off unless they opt in. The consent note says plainly that Sharon, as database owner, can see their data, and looks to fix a reported problem and to check how well the app works (weigh-ins, predictions).
- **The data notice must stay true.** It is the `sheet-data` panel in `index.html`. When data use changes, change its text and raise `NOTICE_VERSION`, so everyone is asked again. Sharon approved the current wording (Dec 31, 2026), so show a draft before changing it, and use the full name Sharon Min. A new table needs `user_id ... on delete cascade` and a line in `DATA_TABLES`, so it can be erased and downloaded.
- **Must work without a wearable.** Testers type things in; a watch only adds detail.
- **Food is logged through the day**, and must stay quick.
- **Works for every cycle type**, including birth control and irregular cycles. Sharon's own data covers only a natural cycle.
- **Design**: Today, Trends and Camp in a bottom tab bar, Settings behind the icon at the top, logging in slide-up panels. It reads like a bank statement: white page, thin lines instead of boxes, and only safety warnings get a colored block. Fig `#5A2A43` for headings, buttons and weight; sage `#B7C36A` and olive `#5E6B2E` for food, progress and picked options. Light mode only. Font: Helvetica Neue / Helvetica. Icons come from the one list at the top of `index.html`, never emoji. Button groups stay on one row. Avoid pastel "shrink it and pink it" styling.

## How Sharon wants code written

- She is new to JavaScript. **Keep code as simple as possible**, and explain the goal of each section in comments, in plain language. Analogies welcome.
- Prefer small, targeted edits over rewrites.
- Escape any user-typed text before putting it in HTML (`escapeHtml`).
- Wrap localStorage reads/writes in try/catch.
- Metric first, imperial second.

## Before saying a change is done

1. Check the JavaScript parses (e.g. extract the last `<script>` block and run `node --check`).
2. If possible, run it in a simulated browser (jsdom) with a fake Supabase client and click through the changed flows.
3. If the change needs a database update, write the new `database/schema_vN.sql` and tell Sharon to run it in Supabase **before** the app change goes live.
4. Commit with a clear message, e.g. `v5: add readiness card`.

## Data so far

- Sharon's Aug 27 - Sep 28, 2026 cut is in an old spreadsheet (`fight_weight_tracker-2.xlsx`, not in the repo). One logged cycle: 27 days. Detrended weight was ~0.27 kg above trend in late luteal (days 21-27) and ~0.24 kg below in the follicular phase (days 6-13). One cycle only: a hint, not a pattern.
- Planned: import that spreadsheet as Camp 1; import the Garmin export (sleep, HRV, resting heart rate) once it arrives.

## Build order (agreed December 2026)

1. Weight check, with the class limit saved outside of camps.
2. Usual week, training modes, quicker food logging.
3. Tester safety: privacy, "fewer numbers" mode, under-fueling warning.
4. Invite testers.
5. Food suggestions, strength logging.
6. Later: cycle-based forecast, watch connections, fight-week coaching.
7. Later: moving up a class. Some fighters are naturally light and must gain weight to find opponents, because the pool of women is small. Don't build it yet, but don't design anything that assumes the goal is always to lose weight.

Working if, after 8 weeks: people weigh in at least 5 mornings a week, and 4-week predictions land within 1 kg of the real 7-day average.

## Next on the list

Where this older list disagrees with the build order above, the build order wins.

- Use v4 daily for 1-2 weeks; Sharon is keeping a list of annoyances to drive v5.
- Import the Aug-Sep cut as Camp 1.
- Garmin data import.
- Invite 2-3 testers with a short consent note: what's collected, who sees it, how to delete it. Meal descriptions go to the AI provider when AI estimates are on.
- Trends: cycle-phase view once there are 2-3 logged cycles.

## Agent skills

### Issue tracker

Tickets are local markdown files under `.scratch/`, ignored by git because this repo is public. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `CONTEXT.md` and `docs/adr/` at the repo root, created when first needed. See `docs/agents/domain.md`.
