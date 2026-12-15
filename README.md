# The Lantern Post

The player companion app for **Calderra**, a shared D&D 5e campaign of standalone one-shots.
Players sign in on their phones and receive in-world letters from the Order of the Dawn Lantern
(one-shot "summons" ending in a personal question), reply and RSVP, and browse the map and chronicle.

- **App:** https://bniem-ops.github.io/the-lantern-post/
- **Map:** https://bniem-ops.github.io/the-lantern-post/map/ (installable: "Add to Home Screen")

## What's in this repo (all public)

| Path | What |
| --- | --- |
| `index.html` | The whole app — vanilla JS, talks to Supabase. No build step. |
| `map/` | The player map (static). **Generated** — synced in from the private canon repo; never hand-edited here. |
| `supabase/` | Database schema, a test seed, and a reset script. |

The app's dev guide is `claude.md`.

## Where the campaign canon lives

The world, adventures, ledger and all DM-only material live in a **separate private repo**
(`bniem-ops/calderra`). The DM curates there what players may see; a GitHub Action builds the
leak-checked map and pushes only that public output into this repo. Nothing private is ever here.

## Supabase

Run `supabase/schema.sql` once on a fresh project. The campaign data (factions, one-shots, etc.)
is seeded from the private repo. The publishable key is safe in `index.html`; the secret key never
goes in the repo — row-level security protects the data.
