// Builds supabase/calderra-data.sql — an idempotent seed that loads Calderra's
// campaign canon into the Lantern Post tables (world_state, factions, adventures,
// adventure_calls, gems).
//
// SOURCE OF TRUTH is the Calderra repo (https://github.com/bniem-ops/calderra).
// This script reads only that repo's *public build output* for anything a player
// can read, so the seed can never expose more than the player map already does:
//
//   • map/data.json       — the leak-checked public projection (titles, acts,
//                           levels, regions, genres, spotlights, statuses,
//                           public records, released teasers, faction reputations).
//   • map/map.config.json — map pin positions (percent of the image), stored as
//                           adventures.map_x / map_y for a future in-app map.
//   • ledger/state.yaml    — read ONLY for the three gem names, so the DM has the
//                           gem scaffold. Gem rows are seeded revealed=false, which
//                           RLS keeps DM-only; private gem *locations* are NOT seeded.
//
// Deliberately NOT seeded (the DM fills these in-app when the time comes):
//   • cold-open teasers for adventures still sealed on the map (future acts).
//   • private gem locations / holders.
//   • scheduled_at for the announced one-shot (set it in the app's One-shots screen).
//
// Re-run after a Calderra session + rebuild:
//   node scripts/build-supabase-data.mjs ../calderra        (or pass the repo path)
// then paste supabase/calderra-data.sql into the Supabase SQL editor (safe to re-run).

import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { join, dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const HERE = dirname(fileURLToPath(import.meta.url));
const OUT = join(HERE, "..", "supabase", "calderra-data.sql");
const CALDERRA = resolve(process.argv[2] || join(HERE, "..", "..", "calderra"));

const data = JSON.parse(readFileSync(join(CALDERRA, "map", "data.json"), "utf8"));
const config = JSON.parse(readFileSync(join(CALDERRA, "map", "map.config.json"), "utf8"));
const pins = config.pins || {};

// --- SQL helpers ------------------------------------------------------------
const q = (v) => (v === null || v === undefined || v === "") ? "null" : "'" + String(v).replace(/'/g, "''") + "'";
const n = (v) => (v === null || v === undefined || v === "" || Number.isNaN(Number(v))) ? "null" : String(Math.round(Number(v)));

// map/data.json status (played | next | planned) -> schema status
const STATUS = { played: "played", next: "announced", planned: "planned" };
// public reputation word -> standing int (-2..2); "Unknown" stays null (not known to players)
const REP = { Hostile: -2, Wary: -1, Neutral: 0, Friendly: 1, Allied: 2 };

// A played session's date (YYYY-MM-DD) becomes a scheduled_at at local midnight (America/New_York = -05:00).
const dateToTs = (d) => d ? `'${d} 00:00:00-05:00'` : "null";

// --- gem names from the ledger (DM-only scaffold) ---------------------------
function gemNames() {
  try {
    const yaml = readFileSync(join(CALDERRA, "ledger", "state.yaml"), "utf8");
    const seg = yaml.split(/\ngems:\s*\n/)[1];
    if (!seg) return [];
    const block = seg.split(/\n[a-z_]+:/)[0]; // stop at the next top-level key
    const gems = [];
    let cur = null;
    for (const line of block.split(/\r?\n/)) {
      const key = line.match(/^ {2}([a-z0-9_-]+):\s*$/i);
      if (key) { cur = { id: key[1], name: null, revealed: false, location: null }; gems.push(cur); continue; }
      if (!cur) continue;
      const nm = line.match(/^ {4}name:\s*(.+?)\s*$/);
      if (nm) cur.name = nm[1].replace(/^["']|["']$/g, "");
      const rv = line.match(/^ {4}revealed:\s*(true|false)\s*$/);
      if (rv) cur.revealed = rv[1] === "true";
      const pl = line.match(/^ {4}public_location:\s*(.+?)\s*$/);
      if (pl) { const v = pl[1].replace(/^["']|["']$/g, ""); cur.location = v || null; }
    }
    return gems.filter((g) => g.name);
  } catch { return []; }
}

// --- build ------------------------------------------------------------------
const L = [];
L.push("-- Calderra campaign seed for The Lantern Post.");
L.push(`-- Generated ${new Date().toISOString().slice(0, 10)} from the Calderra repo's public build output.`);
L.push("-- Run supabase/schema.sql first. This file is idempotent: safe to run again after a rebuild.");
L.push("-- It only writes campaign tables (world_state, factions, adventures, adventure_calls, gems);");
L.push("-- it never touches players, letters, signups or auth.");
L.push("");
L.push("begin;");
L.push("");

// world_state ----------------------------------------------------------------
L.push("-- The realm's peace (0–10).");
L.push(`insert into world_state (id, realm_peace) values (1, ${n(data.realm_peace)})`);
L.push("  on conflict (id) do update set realm_peace = excluded.realm_peace;");
L.push("");

// factions -------------------------------------------------------------------
L.push("-- Factions. reputation is the player-visible standing (-2..2); null = Unknown to players.");
for (const f of data.factions) {
  const rep = Object.prototype.hasOwnProperty.call(REP, f.reputation) ? REP[f.reputation] : null;
  L.push(`insert into factions (name, seat, face, reputation) values (${q(f.name)}, ${q(f.seat)}, ${q(f.face)}, ${rep === null ? "null" : rep})`);
  L.push("  on conflict (name) do update set seat = excluded.seat, face = excluded.face, reputation = excluded.reputation;");
}
L.push("");

// adventures -----------------------------------------------------------------
L.push("-- One-shots. status: played / announced (the next one) / planned. map_x/map_y are percent of the map image.");
for (const s of data.sessions) {
  const pin = pins[s.id] || {};
  const status = STATUS[s.status] || "planned";
  const sched = status === "played" ? dateToTs(s.date) : "null";
  L.push(
    `insert into adventures (number, title, act, level, region, genre, spotlight, map_x, map_y, status, scheduled_at, public_record) values (` +
    `${n(s.number)}, ${q(s.title)}, ${q(s.act)}, ${n(s.level)}, ${q(s.region)}, ${q(s.genre)}, ${q(s.spotlight)}, ` +
    `${n(pin.x)}, ${n(pin.y)}, ${q(status)}, ${sched}, ${q(s.public_record)})`
  );
  L.push(
    "  on conflict (number) do update set title = excluded.title, act = excluded.act, level = excluded.level, " +
    "region = excluded.region, genre = excluded.genre, spotlight = excluded.spotlight, map_x = excluded.map_x, " +
    "map_y = excluded.map_y, status = excluded.status, public_record = excluded.public_record;"
  );
}
L.push("");

// adventure_calls (only teasers already public on the map) -------------------
const released = data.sessions.filter((s) => s.cold_open);
L.push("-- Teasers that are already released on the map. Sealed/future teasers stay out of the DB;");
L.push("-- add them in the app's One-shots screen when the act opens.");
for (const s of released) {
  L.push(
    `insert into adventure_calls (adventure_id, cold_open, released_at)\n` +
    `  select id, ${q(s.cold_open)}, now() from adventures where number = ${n(s.number)}\n` +
    `  on conflict (adventure_id) do update set cold_open = excluded.cold_open, released_at = coalesce(adventure_calls.released_at, excluded.released_at);`
  );
}
L.push("");

// gems -----------------------------------------------------------------------
const gems = gemNames();
L.push("-- The three gems of the Sunfire Crown. Seeded revealed=false (RLS keeps unrevealed gems DM-only).");
L.push("-- Private locations are NOT stored; set revealed=true and a public location in-app to show one.");
if (gems.length) {
  for (const g of gems) {
    L.push(
      `insert into gems (name, location, revealed)\n` +
      `  select ${q(g.name)}, ${q(g.revealed ? g.location : null)}, ${g.revealed ? "true" : "false"}\n` +
      `  where not exists (select 1 from gems where name = ${q(g.name)});`
    );
  }
} else {
  L.push("-- (No gem names found in ledger/state.yaml; nothing seeded.)");
}
L.push("");
L.push("commit;");
L.push("");

mkdirSync(dirname(OUT), { recursive: true });
writeFileSync(OUT, L.join("\n"));
console.log(`Wrote ${OUT}`);
console.log(`  ${data.factions.length} factions, ${data.sessions.length} one-shots, ${released.length} released teasers, ${gems.length} gems, realm_peace ${data.realm_peace}.`);
