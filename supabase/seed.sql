-- A test summons to every current member. Run in the Supabase SQL editor.
with adv as (
  insert into adventures (number, title, act, level, region, genre, status, scheduled_at)
  values (1, 'Hold the Bridge at Harrow''s Ford', 'I', 4, 'March of Thorns',
          'Heroic last stand', 'announced', now() + interval '3 days')
  on conflict (number) do update set status = 'announced', title = excluded.title
  returning id
)
insert into signups (adventure_id, player_id)
select adv.id, p.id from adv cross join profiles p
on conflict do nothing;

insert into letters (recipient_id, adventure_id, subject, body, question, deliver_at)
select p.id, a.id,
  'A summons to Harrow''s Ford',
  E'The garrison left a week ago. Two hundred refugees are camped on the wrong side of the river, and the orc drums started at sunset.\n\nThe Order asks you to hold the bridge until dawn. Come to the Broken Antler at first light.',
  'What do you owe, and to whom?',
  now()
from profiles p
cross join adventures a
where a.number = 1;
