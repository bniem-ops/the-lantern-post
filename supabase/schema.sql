-- The Lantern Post — full schema, access rules and functions for Supabase.
-- Run once in the Supabase SQL editor on a fresh project. Idempotent reset: run drop.sql first.

-- ========== TABLES ==========
create table invites (
  code text primary key,
  label text,
  role text not null default 'player' check (role in ('dm','player')),
  uses_left int,            -- null = unlimited
  expires_at timestamptz    -- null = never
);
create table profiles (
  id uuid primary key references auth.users on delete cascade,
  display_name text not null,
  role text not null check (role in ('dm','player'))
);
create table characters (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references profiles on delete cascade,
  name text not null,
  class text not null,
  subclass text,
  level int check (level between 1 and 20),
  ac int, max_hp int, speed int default 30,
  abilities jsonb not null default '{"str":10,"dex":10,"con":10,"int":10,"wis":10,"cha":10}',
  skill_profs text[] not null default '{}',
  spell_save_dc int, spell_attack_bonus int,
  features text[] not null default '{}',
  revealed boolean not null default false,
  status text not null default 'active' check (status in ('active','retired'))
);
create table character_dm_notes (
  character_id uuid primary key references characters on delete cascade,
  notes text not null default ''
);
create table adventures (
  id uuid primary key default gen_random_uuid(),
  number int not null unique,
  title text not null,
  act text not null,
  level int not null,
  region text not null,
  genre text, spotlight text,
  map_x int, map_y int,
  status text not null default 'planned' check (status in ('planned','announced','played')),
  scheduled_at timestamptz,
  public_record text
);
create table adventure_calls (
  adventure_id uuid primary key references adventures on delete cascade,
  cold_open text not null,
  released_at timestamptz
);
create table signups (
  adventure_id uuid not null references adventures on delete cascade,
  player_id uuid not null references profiles on delete cascade,
  character_id uuid references characters on delete set null,
  rsvp text not null default 'pending' check (rsvp in ('pending','yes','maybe','no')),
  attended boolean not null default false,
  primary key (adventure_id, player_id)
);
create unique index signups_one_character_per_adventure
  on signups(adventure_id, character_id) where character_id is not null;
create table letters (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references profiles on delete cascade,
  adventure_id uuid references adventures on delete set null,
  kind text not null default 'summons' check (kind in ('summons','letter','handout','recap')),
  sender_name text not null default 'Ser Maren Aldwyn',
  subject text not null,
  body text not null,
  question text,
  deliver_at timestamptz,          -- null means draft
  opened_at timestamptz
);
create table letter_replies (
  letter_id uuid primary key references letters on delete cascade,
  body text not null,
  created_at timestamptz not null default now()
);
create table factions (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  seat text, face text,
  reputation int check (reputation between -2 and 2)
);
create table gems (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  location text,
  revealed boolean not null default false
);
create table world_state (
  id int primary key default 1 check (id = 1),
  realm_peace int not null default 5 check (realm_peace between 0 and 10)
);

-- ========== HELPERS ==========
create function is_member() returns boolean
language sql stable security definer set search_path = public as
$$ select exists (select 1 from profiles where id = auth.uid()) $$;

create function is_dm() returns boolean
language sql stable security definer set search_path = public as
$$ select exists (select 1 from profiles where id = auth.uid() and role = 'dm') $$;

create function protect_character_reveal() returns trigger
language plpgsql set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    if new.revealed and auth.uid() is not null and not is_dm() then
      raise exception 'only the DM can reveal a hero';
    end if;
  elsif new.revealed is distinct from old.revealed
     and auth.uid() is not null and not is_dm() then
    raise exception 'only the DM can reveal a hero';
  end if;
  return new;
end $$;
create trigger protect_character_reveal_before_insert
  before insert on characters for each row execute function protect_character_reveal();
create trigger protect_character_reveal_before_update
  before update of revealed on characters for each row execute function protect_character_reveal();

-- Call once after sign-up. Creates a profile only for a valid code.
create function claim_invite(p_code text, p_display_name text) returns boolean
language plpgsql security definer set search_path = public as $$
declare v_invite invites;
begin
  if auth.uid() is null then return false; end if;
  if exists (select 1 from profiles where id = auth.uid()) then
    return true;
  end if;
  select * into v_invite from invites
  where code = p_code
    and (expires_at is null or expires_at > now())
    and (uses_left is null or uses_left > 0)
  for update;
  if not found then return false; end if;
  insert into profiles (id, display_name, role)
  values (auth.uid(), coalesce(nullif(trim(p_display_name), ''), 'Adventurer'), v_invite.role);
  if v_invite.uses_left is not null then
    update invites set uses_left = uses_left - 1 where code = v_invite.code;
  end if;
  return true;
end $$;

create function open_letter(p_letter uuid) returns void
language sql security definer set search_path = public as $$
  update letters set opened_at = coalesce(opened_at, now())
  where id = p_letter and recipient_id = auth.uid() and deliver_at <= now()
$$;

create function set_rsvp(p_adventure uuid, p_rsvp text, p_character uuid default null) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_rsvp is null or p_rsvp not in ('yes','maybe','no') then
    raise exception 'invalid RSVP';
  end if;
  if p_rsvp = 'no' then
    p_character := null;
  elsif p_character is not null and not exists
     (select 1 from characters where id = p_character and owner_id = auth.uid() and status = 'active') then
    raise exception 'not an available hero';
  end if;
  begin
    update signups set rsvp = p_rsvp, character_id = p_character
    where adventure_id = p_adventure and player_id = auth.uid()
      and exists (select 1 from adventures where id = p_adventure and status = 'announced');
    if not found then raise exception 'no open invite'; end if;
  exception when unique_violation then
    raise exception 'hero already taken';
  end;
end $$;

create function reveal_adventure_characters() returns trigger
language plpgsql set search_path = public as $$
begin
  if new.status = 'played' and old.status is distinct from 'played' then
    update characters c set revealed = true
    from signups s
    where s.adventure_id = new.id and s.character_id = c.id;
  end if;
  return new;
end $$;
create trigger reveal_adventure_characters_after_played
  after update of status on adventures
  for each row execute function reveal_adventure_characters();

-- ========== GRANTS (RLS then narrows the rows) ==========
grant select, insert, update, delete on
  invites, profiles, characters, character_dm_notes, adventures, adventure_calls,
  signups, letters, letter_replies, factions, gems, world_state
to authenticated;
revoke execute on function is_member(), is_dm(), claim_invite(text, text), open_letter(uuid),
  set_rsvp(uuid,text,uuid) from public, anon;
grant execute on function is_member(), is_dm(), claim_invite(text, text), open_letter(uuid),
  set_rsvp(uuid,text,uuid) to authenticated;

-- ========== ROW-LEVEL SECURITY ==========
do $$
declare t text;
begin
  foreach t in array array['invites','profiles','characters','character_dm_notes',
    'adventures','adventure_calls','signups','letters','letter_replies','factions','gems','world_state']
  loop
    execute format('alter table %I enable row level security', t);
    execute format('create policy dm_all on %I for all to authenticated using (is_dm()) with check (is_dm())', t);
  end loop;
end $$;

create policy member_read on profiles    for select to authenticated using (is_member());
create policy character_read on characters for select to authenticated
  using (is_member() and (owner_id = auth.uid() or revealed));
create policy member_read on adventures  for select to authenticated using (is_member());
create policy member_read on factions    for select to authenticated using (is_member());
create policy member_read on world_state for select to authenticated using (is_member());
create policy revealed_read on gems for select to authenticated using (is_member() and revealed);
create policy released_read on adventure_calls for select to authenticated
  using (is_member() and released_at <= now());

create policy own_insert on characters for insert to authenticated
  with check (is_member() and owner_id = auth.uid());
create policy own_update on characters for update to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());

create policy signup_visibility on signups for select to authenticated
  using (is_member() and (player_id = auth.uid() or exists (
    select 1 from adventures a where a.id = signups.adventure_id and a.status = 'played'
  )));

create policy own_delivered on letters for select to authenticated
  using (recipient_id = auth.uid() and deliver_at <= now());

create policy own_reply_read on letter_replies for select to authenticated
  using (exists (select 1 from letters l where l.id = letter_id and l.recipient_id = auth.uid()));
create policy own_reply_insert on letter_replies for insert to authenticated
  with check (exists (select 1 from letters l where l.id = letter_id
    and l.recipient_id = auth.uid() and l.deliver_at <= now()));
create policy own_reply_update on letter_replies for update to authenticated
  using (exists (select 1 from letters l where l.id = letter_id and l.recipient_id = auth.uid()))
  with check (exists (select 1 from letters l where l.id = letter_id and l.recipient_id = auth.uid()));
