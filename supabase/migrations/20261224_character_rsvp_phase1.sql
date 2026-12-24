begin;

alter table characters
  add column revealed boolean not null default false,
  alter column level drop not null,
  alter column level drop default;

update characters set revealed = true;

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

drop policy member_read on characters;
create policy character_read on characters for select to authenticated
  using (is_member() and (owner_id = auth.uid() or revealed));

drop policy member_read on signups;
create policy signup_visibility on signups for select to authenticated
  using (is_member() and (player_id = auth.uid() or exists (
    select 1 from adventures a where a.id = signups.adventure_id and a.status = 'played'
  )));

create unique index signups_one_character_per_adventure
  on signups(adventure_id, character_id) where character_id is not null;

create or replace function set_rsvp(p_adventure uuid, p_rsvp text, p_character uuid default null) returns void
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

commit;
