-- Removes all Lantern Post tables (old and new) and functions. Deletes their data.
-- Does NOT touch auth.users, so existing logins remain.
drop table if exists
  letter_replies, letters, signups, adventure_calls, adventures,
  character_dm_notes, characters, gems, factions, world_state,
  profiles, invites, allowed_emails
cascade;

drop function if exists is_member();
drop function if exists is_dm();
drop function if exists claim_invite();
drop function if exists claim_invite(text, text);
drop function if exists open_letter(uuid);
drop function if exists set_rsvp(uuid, text, uuid);
drop function if exists reveal_adventure_characters();
drop function if exists protect_character_reveal();
