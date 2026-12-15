-- Calderra campaign seed for The Lantern Post.
-- Generated 2026-12-15 from the Calderra repo's public build output.
-- Run supabase/schema.sql first. This file is idempotent: safe to run again after a rebuild.
-- It only writes campaign tables (world_state, factions, adventures, adventure_calls, gems);
-- it never touches players, letters, signups or auth.

begin;

-- The realm's peace (0–10).
insert into world_state (id, realm_peace) values (1, 4)
  on conflict (id) do update set realm_peace = excluded.realm_peace;

-- Factions. reputation is the player-visible standing (-2..2); null = Unknown to players.
insert into factions (name, seat, face, reputation) values ('Order of the Dawn Lantern', 'The Lanternhold', 'Ser Maren Aldwyn', 1)
  on conflict (name) do update set seat = excluded.seat, face = excluded.face, reputation = excluded.reputation;
insert into factions (name, seat, face, reputation) values ('The Regency', 'The Heartlands', 'Regent Lysander Vael', 0)
  on conflict (name) do update set seat = excluded.seat, face = excluded.face, reputation = excluded.reputation;
insert into factions (name, seat, face, reputation) values ('House Ironhart', 'March of Thorns', 'Duchess Brenna Ironhart', -1)
  on conflict (name) do update set seat = excluded.seat, face = excluded.face, reputation = excluded.reputation;
insert into factions (name, seat, face, reputation) values ('Saltreach Compact', 'Saltreach Coast', 'Guildmistress Odessa Reef', 0)
  on conflict (name) do update set seat = excluded.seat, face = excluded.face, reputation = excluded.reputation;
insert into factions (name, seat, face, reputation) values ('Stonecrown Holds', 'Ironspine Mountains', 'Thane Durgan Stonecrown', 0)
  on conflict (name) do update set seat = excluded.seat, face = excluded.face, reputation = excluded.reputation;
insert into factions (name, seat, face, reputation) values ('The Ashen Pretender', 'Ashen Frontier', 'Unknown — masked', null)
  on conflict (name) do update set seat = excluded.seat, face = excluded.face, reputation = excluded.reputation;

-- One-shots. status: played / announced (the next one) / planned. map_x/map_y are percent of the map image.
insert into adventures (number, title, act, level, region, genre, spotlight, map_x, map_y, status, scheduled_at, public_record) values (0, 'Festival of the Accord', 'Prologue', 4, 'Greenhollow Shires', 'Village festival & trials', 'Face, brain, sneak, muscle', 38, 52, 'played', null, 'Strangers who came to Millhaven''s summer Festival were named champions by the crowd and defeated the Verdant Court''s Challenger at sundown. The Accord holds for another year.')
  on conflict (number) do update set title = excluded.title, act = excluded.act, level = excluded.level, region = excluded.region, genre = excluded.genre, spotlight = excluded.spotlight, map_x = excluded.map_x, map_y = excluded.map_y, status = excluded.status, public_record = excluded.public_record;
insert into adventures (number, title, act, level, region, genre, spotlight, map_x, map_y, status, scheduled_at, public_record) values (1, 'The Line at Harrow''s Ford', 'I', 4, 'The March of Thorns', 'Last stand, or last bridge', 'Muscle, support', 44, 28, 'played', '2026-11-20 00:00:00-05:00', 'The Lantern-sworn held the last bridge at Harrow''s Ford against an orc warband from beyond the Thornwall. When the defenders began to tire, the warband''s champion called a duel under clan law. The fight ended in terms agreed on the bridge. The warband went back north across the river and left the bridge standing.')
  on conflict (number) do update set title = excluded.title, act = excluded.act, level = excluded.level, region = excluded.region, genre = excluded.genre, spotlight = excluded.spotlight, map_x = excluded.map_x, map_y = excluded.map_y, status = excluded.status, public_record = excluded.public_record;
insert into adventures (number, title, act, level, region, genre, spotlight, map_x, map_y, status, scheduled_at, public_record) values (2, 'The Black Gull', 'I', 5, 'The Saltreach Coast', 'Swashbuckling sea chase', 'Face, sneak', 92, 56, 'announced', null, null)
  on conflict (number) do update set title = excluded.title, act = excluded.act, level = excluded.level, region = excluded.region, genre = excluded.genre, spotlight = excluded.spotlight, map_x = excluded.map_x, map_y = excluded.map_y, status = excluded.status, public_record = excluded.public_record;
insert into adventures (number, title, act, level, region, genre, spotlight, map_x, map_y, status, scheduled_at, public_record) values (3, 'The Millhaven Harvest', 'I', 5, 'Greenhollow Shires', 'Village defence', 'Face, muscle', 34, 58, 'planned', null, null)
  on conflict (number) do update set title = excluded.title, act = excluded.act, level = excluded.level, region = excluded.region, genre = excluded.genre, spotlight = excluded.spotlight, map_x = excluded.map_x, map_y = excluded.map_y, status = excluded.status, public_record = excluded.public_record;
insert into adventures (number, title, act, level, region, genre, spotlight, map_x, map_y, status, scheduled_at, public_record) values (4, 'The Feast of Banners', 'II', 6, 'The Heartlands', 'Murder mystery', 'Face, brain', 58, 57, 'planned', null, null)
  on conflict (number) do update set title = excluded.title, act = excluded.act, level = excluded.level, region = excluded.region, genre = excluded.genre, spotlight = excluded.spotlight, map_x = excluded.map_x, map_y = excluded.map_y, status = excluded.status, public_record = excluded.public_record;
insert into adventures (number, title, act, level, region, genre, spotlight, map_x, map_y, status, scheduled_at, public_record) values (5, 'The Regent''s Vault', 'II', 7, 'The Heartlands', 'Heist', 'Sneak, brain', 50, 42, 'planned', null, null)
  on conflict (number) do update set title = excluded.title, act = excluded.act, level = excluded.level, region = excluded.region, genre = excluded.genre, spotlight = excluded.spotlight, map_x = excluded.map_x, map_y = excluded.map_y, status = excluded.status, public_record = excluded.public_record;
insert into adventures (number, title, act, level, region, genre, spotlight, map_x, map_y, status, scheduled_at, public_record) values (6, 'The Dragon of Mount Kharag', 'II', 9, 'The Ironspine Mountains', 'Dragon hunt or negotiation', 'Everyone', 76, 25, 'planned', null, null)
  on conflict (number) do update set title = excluded.title, act = excluded.act, level = excluded.level, region = excluded.region, genre = excluded.genre, spotlight = excluded.spotlight, map_x = excluded.map_x, map_y = excluded.map_y, status = excluded.status, public_record = excluded.public_record;
insert into adventures (number, title, act, level, region, genre, spotlight, map_x, map_y, status, scheduled_at, public_record) values (7, 'The Pretender''s Mask', 'III', 11, 'The Ashen Frontier', 'Infiltration', 'Sneak, face', 15, 50, 'planned', null, null)
  on conflict (number) do update set title = excluded.title, act = excluded.act, level = excluded.level, region = excluded.region, genre = excluded.genre, spotlight = excluded.spotlight, map_x = excluded.map_x, map_y = excluded.map_y, status = excluded.status, public_record = excluded.public_record;
insert into adventures (number, title, act, level, region, genre, spotlight, map_x, map_y, status, scheduled_at, public_record) values (8, 'The Forging', 'III', 12, 'The Ironspine Mountains', 'Escort, siege and ritual', 'Everyone', 80, 18, 'planned', null, null)
  on conflict (number) do update set title = excluded.title, act = excluded.act, level = excluded.level, region = excluded.region, genre = excluded.genre, spotlight = excluded.spotlight, map_x = excluded.map_x, map_y = excluded.map_y, status = excluded.status, public_record = excluded.public_record;
insert into adventures (number, title, act, level, region, genre, spotlight, map_x, map_y, status, scheduled_at, public_record) values (9, 'The Council of Banners', 'III', 13, 'The Heartlands', 'Finale', 'Everyone', 61, 45, 'planned', null, null)
  on conflict (number) do update set title = excluded.title, act = excluded.act, level = excluded.level, region = excluded.region, genre = excluded.genre, spotlight = excluded.spotlight, map_x = excluded.map_x, map_y = excluded.map_y, status = excluded.status, public_record = excluded.public_record;

-- Teasers that are already released on the map. Sealed/future teasers stay out of the DB;
-- add them in the app's One-shots screen when the act opens.
insert into adventure_calls (adventure_id, cold_open, released_at)
  select id, 'The Saltreach Compact will pay a fortune to whoever sinks the Black Gull. Her captain swears he''s protecting the coast, not raiding it.', now() from adventures where number = 2
  on conflict (adventure_id) do update set cold_open = excluded.cold_open, released_at = coalesce(adventure_calls.released_at, excluded.released_at);
insert into adventure_calls (adventure_id, cold_open, released_at)
  select id, 'Two armies reached Greenhollow on the same morning, and both want Millhaven''s harvest.', now() from adventures where number = 3
  on conflict (adventure_id) do update set cold_open = excluded.cold_open, released_at = coalesce(adventure_calls.released_at, excluded.released_at);

-- The three gems of the Sunfire Crown. Seeded revealed=false (RLS keeps unrevealed gems DM-only).
-- Private locations are NOT stored; set revealed=true and a public location in-app to show one.
insert into gems (name, location, revealed)
  select 'The Heart gem', null, false
  where not exists (select 1 from gems where name = 'The Heart gem');
insert into gems (name, location, revealed)
  select 'The Will gem', null, false
  where not exists (select 1 from gems where name = 'The Will gem');
insert into gems (name, location, revealed)
  select 'The Mind gem', null, false
  where not exists (select 1 from gems where name = 'The Mind gem');

commit;
