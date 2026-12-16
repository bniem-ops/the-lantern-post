# The Lantern Post — project guide for Claude Code

A small D&D companion web app. Players of a home campaign ("Calderra") sign in on
their phones and receive in-world letters from the **Order of the Dawn Lantern** —
one-shot invitations ("summons") that end with a personal question for their
character. They reply, RSVP, and (later) browse past one-shots and a campaign map.
The DM writes and schedules those letters and manages the one-shots.

This file is the handoff for continuing the build in VS Code. Read it fully before
changing anything.

## Status

- **Live site:** https://bniem-ops.github.io/the-lantern-post/ (GitHub Pages, repo `bniem-ops/the-lantern-post`, branch `main`, `/ (root)`).
- **Backend:** a Supabase project (email+password auth, Postgres, row-level security). The schema has been run and confirmed working in production.
- **Phase 1 (done, deployed):** sign-in / join-by-code, inbox ("Post"), letter view (open, reply, RSVP, pick a PC).
- **Phase 2 (done, deployed):** DM-only Compose and One-shots screens.
- **Phase 3 (in progress):** redesigned shell (Hearth hub + bottom tabs) and the campaign/map.
- The app is one file, **`index.html`** — no build step. The **player map** under `map/` is built
  elsewhere: it is synced in automatically from the **private** canon repo (see "Canon lives in a
  private repo" below). Never hand-edit `map/`.

## Architecture

- **`index.html`** — the entire front end. Vanilla JS in one IIFE, no framework, no bundler.
  - `supabase-js@2` is loaded from jsDelivr (CDN) via a `<script>` tag.
  - A `CONFIG` block at the top holds `SUPABASE_URL` and `SUPABASE_ANON` (the Supabase project URL and **publishable** key). In the repo these may be placeholders; the deployed copy has the real values.
  - Supabase handles session persistence (localStorage) itself.
- **`supabase/schema.sql`** — full schema, functions, grants and RLS policies. Run once on a fresh project.
- **`supabase/seed.sql`** — inserts a test one-shot + signups + a summons to every current member.
- **`supabase/drop.sql`** — drops everything (tables + functions) for a clean reset. Does not touch `auth.users`.
- **`map/`** — the player map app (static). **Generated**, synced in from the private canon repo; do not edit here.

### Canon lives in a private repo
The Calderra campaign canon (world, adventures, ledger, stat blocks, secrets) lives in a separate
**private** repo, `bniem-ops/calderra`. The DM works there with Claude and curates what players see.
On each push, that repo builds the leak-checked player map and **pushes `map/` into this repo**
(a `calderra-sync[bot]` commit) — so nothing private ever reaches this public repo. The Supabase
campaign seed (`calderra-data.sql`, which names the gems) is generated and kept on the private side;
the DM applies it in the SQL editor. **Do not** add canon, that seed, or its generator to this repo.

### Deploy
This repo is public. Commit to `main` and push (including the bot's map syncs); GitHub Pages rebuilds
from branch `main` / `/ (root)` in 1–2 minutes. `index.html` must stay at the repo root. Only public
files live here (app + `map/` + schema/seed/drop SQL), so serving the root is fine.

Pages **Source** must stay on **Deploy from a branch** → `main` / `/ (root)` (Settings → Pages). We
chose branch mode over a GitHub Actions workflow on purpose: the site is static with no build step, so
branch mode deploys the same files at the same URL with nothing to maintain. If a push ever stops
deploying, check that this setting hasn't flipped to "GitHub Actions" (which would look for a workflow
YAML this repo doesn't have) and that Actions are enabled for the repo.

**Always test locally before you push.** There is no staging — `main` is live to players the moment
Pages rebuilds, and the single-file app has no CI gate. Before every push: start a local session
(see **Run locally**), click through the change in a phone-width viewport, and for any `index.html`
edit run a JS syntax check (`node --check` on the extracted `<script>`). Only push once it's validated.

### Run locally
Serve over **http**, not `file://`: run `python3 -m http.server` in the repo root and open the printed
URL. The app talks to the live Supabase project (auth + data work once `CONFIG` has real values), and the
**Map** tab `fetch()`es `map/data.json` + `map/map.config.json` — both need http, so opening `index.html`
directly as a file leaves auth broken and the map blank. Quick click-through before pushing: sign in →
**Post** (open a letter, reply, RSVP, pick a PC) → **Map** (tap pins/chips, zoom toggle, Story/Road/Realm
sub-tabs) → **Account** / DM tools via the header avatar if you're the DM. (To work on the map itself, do
it in the private `calderra` repo and let it sync here.)

## Supabase config & secrets

- `SUPABASE_ANON` is the **publishable** key (`sb_publishable_...`, formerly the "anon" key).
  It is designed to be exposed in the browser; committing it is fine. RLS is what protects data.
- **Never** put the **secret** key (`sb_secret_...` / `service_role`) in this repo or the
  front end. It bypasses RLS.
- Dashboard: **Connect** button, or Project Settings → **Data API** (URL) and **API Keys** (keys).
- Auth settings in use: Email provider **enabled**, "Allow new users to sign up" **on**,
  "Confirm email" **off** (no email delivery is configured — sign-up must return a session immediately).

## Data model (see `supabase/schema.sql` for the source of truth)

- `invites` — join codes. `code` (pk), `label`, `role` ('dm'|'player'), `uses_left` (null=unlimited), `expires_at` (null=never).
- `profiles` — one per member. `id` (= `auth.users.id`), `display_name`, `role`.
- `characters` — PCs. `owner_id`→profiles, `name`, `class`, `subclass`, `level`, `abilities` (jsonb), `skill_profs` (text[]), `ac`, `max_hp`, `speed`, `spell_save_dc`, `spell_attack_bonus`, `features` (text[]), `status` ('active'|'retired'). Mirrors the fields in the repo's older `pc-editor.html`.
- `character_dm_notes` — `character_id` (pk)→characters, `notes`. Separate table so RLS can keep it DM-only.
- `adventures` — one-shots. `number` (unique), `title`, `act`, `level`, `region`, `genre`, `spotlight`, `map_x`, `map_y`, `status` ('planned'|'announced'|'played'), `scheduled_at`, `public_record`.
- `adventure_calls` — `adventure_id` (pk)→adventures, `cold_open` (teaser), `released_at` (null = not yet released).
- `signups` — `(adventure_id, player_id)` pk, `character_id`, `rsvp` ('pending'|'yes'|'maybe'|'no'), `attended`.
- `letters` — `recipient_id`→profiles, `adventure_id` (nullable), `kind`, `sender_name`, `subject`, `body`, `question`, `deliver_at` (null = draft; future = scheduled), `opened_at`.
- `letter_replies` — `letter_id` (pk)→letters, `body`, `created_at`.
- `factions`, `gems`, `world_state` — campaign/world state, seeded from the canon (private repo) via `calderra-data.sql`, which the DM applies in the SQL editor.

## Access model (RLS) — important

Every table has RLS on. A DM (`profiles.role='dm'`) has full access to everything via a
`dm_all` policy. Players are narrowed:

- **Letters:** a player reads only their own, and only once `deliver_at <= now()`. This is why
  drafts (null `deliver_at`) and scheduled/future letters are invisible until due — the DB
  enforces it, so front-end queries can be naive.
- **Replies:** a player can insert/read/update only the reply to their own delivered letter.
- **Characters:** every member can *read* all PCs (by design — players may run each other's PCs);
  only the owner (and DM) can *insert/update* a PC.
- **Signups / adventures / factions / world_state:** members read; DM writes.
- **`adventure_calls` (teasers):** members read only when `released_at <= now()`.
- **`gems`:** members read only rows where `revealed = true`.
- **`character_dm_notes`, `invites`:** DM only.

### RPCs (security-definer functions — call via `sb.rpc(...)`)

- `claim_invite(p_code text, p_display_name text) -> boolean` — call once right after sign-up.
  Creates the caller's `profiles` row if the code is valid (and decrements a limited code).
  Returns true if the caller is now a member. Idempotent: an existing member returns true
  without consuming a code or changing role (so a player can't self-promote with a DM code).
- `open_letter(p_letter uuid)` — sets `opened_at` on the caller's own delivered letter.
- `set_rsvp(p_adventure uuid, p_rsvp text, p_character uuid)` — updates the caller's signup;
  rejects a character the caller doesn't own, and requires the adventure to be `announced`.

Bootstrapping the DM: seed a single-use `role='dm'` code via SQL, then sign up in the app with it.

## Front-end structure (`index.html`)

One IIFE. Key pieces:
- `init()` → `loadProfile()` → `buildTabs()` → `renderTab()`.
- `buildTabs()` adds the **Compose** and **One-shots** tabs only when `profile.role==='dm'`.
  This is convenience, not security — RLS is the real guard, so never rely on hiding a tab.
- Screen renderers: `renderAuth` (sign in / join), `renderClaim` (signed in, no profile yet),
  `renderInbox`, `openLetter`, `renderCompose` (DM), `renderAdventures`/`editAdventure` (DM),
  `renderAccount`.
- Helpers: `esc` (HTML-escape — always escape DB text into templates), `fmtDate`,
  `toLocalInput`/`fromLocalInput` (for `datetime-local` ↔ ISO).
- Scheduling a letter = setting a future `deliver_at`. No cron/job; RLS hides it until due.
- Related reads use PostgREST embeds, e.g. signups roster:
  `.select("rsvp,attended,player_id,character_id,profiles(display_name),characters(name,class)")`.

## Conventions & gotchas

- **Always `esc()`** any DB/user string placed into innerHTML.
- **Don't trust the UI for access** — enforce everything in RLS/RPCs. Tab hiding is cosmetic.
- Keep the publishable key in the file; keep the secret key out of the repo entirely.
- `index.html` must remain served at the Pages root (or update Pages settings).
- supabase-js is loaded from a CDN; an offline/blocked CDN shows a graceful "couldn't load" state.
- If you refactor to modules/Vite, you must add a build+deploy step and repoint GitHub Pages
  (e.g. a Pages Action publishing `dist/`), or deployment breaks.

## Testing done so far

- SQL (schema, policies, the three RPCs, the reply-update path, the DM write paths, the seed)
  was verified on a local Postgres 16 with a small stand-in for Supabase `auth.uid()`/`auth.jwt()`.
  Re-run that style of check if you change policies or functions.
- JS was syntax-checked with `node --check`. There is no automated UI test harness yet.

## Roadmap

- **Phase 2 remainder:** a DM "Players / codes" screen to mint and revoke join codes in-app
  (currently seeded via `supabase/seed.sql` or the SQL editor).
- **Phase 3:** move the Calderra map's campaign data (currently hard-coded in a separate
  `Calderra Campaign Map` artifact) into `adventures`/`factions`/`gems`/`world_state`, then add
  **Map**, **Chronicle** (played one-shots + who ran which PC) and **Heroes** (PC editor,
  reusing `pc-editor.html`'s fields) tabs.
- **Phase 4:** installable PWA, push notifications, handout images on letters, live initiative.

Design language to match: parchment + ink, gold accents, `IM Fell English` headings,
`Alegreya Sans` body, light/dark via `prefers-color-scheme`. Tokens are defined at the top of
`index.html`'s `<style>` and mirror the Calderra map artifact.
