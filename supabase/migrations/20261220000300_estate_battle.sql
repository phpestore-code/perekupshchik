-- 4.10. A round starts Monday at 00:00 UTC. Historical company IDs and
-- names survive dissolution, so earned rewards remain available.
alter table estate_online.players add column prestige bigint not null default 0;

create table estate_online.missions (
 player bigint primary key references estate_online.players on delete cascade,
 company bigint not null,
 week_start date not null,
 district smallint not null check(district between 1 and 3),
 task smallint not null check(task between 0 and 3),
 ready_at timestamptz not null
);
create table estate_online.battle_scores (
 week_start date not null,
 district smallint not null check(district between 1 and 3),
 player bigint not null references estate_online.players on delete cascade,
 company bigint not null,
 name text not null,
 points bigint not null check(points>0),
 counts int[] not null,
 reached timestamptz not null,
 primary key(week_start,district,player)
);
create index battle_scores_player on estate_online.battle_scores(player,week_start);
create index battle_scores_company on estate_online.battle_scores(week_start,district,company);
create table estate_online.victories (
 week_start date not null,
 district smallint not null,
 company bigint not null,
 name text not null,
 primary key(week_start,district)
);
create table estate_online.battle_rewards (
 id bigint generated always as identity primary key,
 player bigint not null references estate_online.players on delete cascade,
 week_start date not null,
 district smallint not null,
 claimed_at timestamptz,
 unique(player,week_start,district),
 foreign key(week_start,district) references estate_online.victories
);
create index battle_rewards_round on estate_online.battle_rewards(week_start,district);

alter table estate_online.missions enable row level security;
alter table estate_online.battle_scores enable row level security;
alter table estate_online.victories enable row level security;
alter table estate_online.battle_rewards enable row level security;
revoke all on estate_online.missions,estate_online.battle_scores,estate_online.victories,estate_online.battle_rewards from public,anon,authenticated;
revoke all on sequence estate_online.battle_rewards_id_seq from public,anon,authenticated;

-- Also applies to membership changes through the 4.9 endpoint.
create function estate_online.clear_mission() returns trigger
language plpgsql security invoker set search_path='' as $$
begin
 delete from estate_online.missions where player=new.id;
 return new;
end $$;
revoke all on function estate_online.clear_mission() from public,anon,authenticated;
create trigger clear_on_change after update of company on estate_online.players
 for each row when (old.company is distinct from new.company)
 execute function estate_online.clear_mission();

create function estate_online.battle(op text,args jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare
 uid uuid:=auth.uid();
 me estate_online.players;
 active_task estate_online.missions;
 stamp timestamptz;
 monday date;
 boundary timestamptz;
 area int;
 kind int;
 due timestamptz;
 base jsonb;
 payment jsonb;
 rate int;
 extra bigint;
 barred boolean;
begin
 if uid is null then raise exception 'Войди в игру'; end if;
 perform pg_advisory_xact_lock(4800048);
 stamp:=clock_timestamp();
 monday:=date_trunc('week',stamp at time zone 'UTC')::date;
 boundary:=(monday+7)::timestamp at time zone 'UTC';

 -- Settle outstanding auctions before measuring the rent-only balance delta.
 if op in ('mission','collect','claim','rent') then
   base:=estate_online.social('state','{}');
 else
   base:=estate_online.social(op,args);
 end if;
 if base ? 'new' then return base; end if;
 select * into strict me from estate_online.players where account=uid;
 delete from estate_online.missions where player=me.id and (week_start<>monday or company is distinct from me.company);

 -- Each distinct district produces exactly one winner. Only newly closed
 -- rounds issue rewards, even when several inactive weeks have elapsed.
 with totals as (
    select s.week_start,s.district,s.company,max(s.name) as name,
           sum(s.points) as score,max(s.reached) as reached_at
      from estate_online.battle_scores s
     where s.week_start<monday and not exists(
       select from estate_online.victories v where v.week_start=s.week_start and v.district=s.district
     )
     group by s.week_start,s.district,s.company
 ), winners as (
    insert into estate_online.victories(week_start,district,company,name)
      select distinct on (week_start,district) week_start,district,company,name
      from totals order by week_start,district,score desc,reached_at,company
    on conflict do nothing returning week_start,district,company
 )
 insert into estate_online.battle_rewards(player,week_start,district)
    select s.player,w.week_start,w.district from winners w
      join estate_online.battle_scores s using(week_start,district,company)
    on conflict do nothing;

 select count(*)*10 into rate from estate_online.victories v
  where v.week_start=monday-7 and v.company=me.company;
 select exists(select from estate_online.battle_scores s where s.week_start=monday
    and s.player=me.id and s.company is distinct from me.company) into barred;

 if op='mission' then
   if me.company is null then raise exception 'Сначала вступи в компанию'; end if;
   if barred then raise exception 'До понедельника ты выступаешь за предыдущую компанию'; end if;
   if exists(select from estate_online.missions where player=me.id) then raise exception 'Сначала заверши текущее задание'; end if;
   area:=(args->>'district')::int;
   kind:=(args->>'task')::int;
   if area is null or area not between 1 and 3 or kind is null or kind not between 0 and 3 then
     raise exception 'Выбери район и задание';
   end if;
   due:=stamp+(15+kind*10)*interval '1 second';
   if due>=boundary then raise exception 'Раунд заканчивается. Начни задание в новом раунде'; end if;
   insert into estate_online.missions(player,company,week_start,district,task,ready_at)
     values(me.id,me.company,monday,area,kind,due);
 elsif op='collect' then
   delete from estate_online.missions where player=me.id and company=me.company
    and week_start=monday and ready_at<=stamp returning * into active_task;
   if not found then raise exception 'Нет завершённого задания'; end if;
   kind:=active_task.task;
   insert into estate_online.battle_scores as prev(week_start,district,player,company,name,points,counts,reached)
     select monday,active_task.district,me.id,c.id,c.name,40+kind*20,
            array[(kind=0)::int,(kind=1)::int,(kind=2)::int,(kind=3)::int],stamp
     from estate_online.companies c where c.id=me.company
     on conflict(week_start,district,player) do update set
        points=prev.points+excluded.points,reached=excluded.reached,
        counts=array[prev.counts[1]+excluded.counts[1],prev.counts[2]+excluded.counts[2],
                     prev.counts[3]+excluded.counts[3],prev.counts[4]+excluded.counts[4]]
     where prev.company=excluded.company;
   if not found then raise exception 'Компания изменилась'; end if;
 elsif op='claim' then
   update estate_online.battle_rewards set claimed_at=stamp
    where player=me.id and id=(args->>'id')::bigint and claimed_at is null;
   if not found then raise exception 'Награда недоступна или уже получена'; end if;
   update estate_online.players set prestige=prestige+1,cash=cash+120000 where id=me.id returning * into me;
   base:=base||jsonb_build_object('cash',me.cash);
 elsif op='rent' then
   payment:=estate_online.play('rent','{}');
   extra:=((payment->>'cash')::bigint-me.cash)*rate/100;
   if extra>0 then update estate_online.players set cash=cash+extra where id=me.id; end if;
   base:=base||payment||jsonb_build_object('cash',(payment->>'cash')::bigint+extra);
 end if;

 return base||jsonb_build_object('battle',jsonb_build_object(
   'left',ceil(extract(epoch from (boundary-stamp))),
   'prestige',me.prestige,'bonus',rate,'locked',barred,
   'active',(select jsonb_build_object('district',m.district,'task',m.task,
     'left',greatest(0,ceil(extract(epoch from (m.ready_at-stamp)))))
     from estate_online.missions m where m.player=me.id),
   'rewards',coalesce((select jsonb_agg(jsonb_build_object(
       'id',r.id,'district',r.district,'name',v.name,'amount',120000) order by r.id)
     from estate_online.battle_rewards r join estate_online.victories v using(week_start,district)
     where r.player=me.id and r.claimed_at is null),'[]'::jsonb),
   'districts',(with ranks as (
      select s.district,s.company as id,max(s.name) as name,sum(s.points) as score,max(s.reached) as reached_at
       from estate_online.battle_scores s where s.week_start=monday group by s.district,s.company
     )
     select jsonb_agg(jsonb_build_object(
       'id',d.id,'owner',v.name,
       'leaders',coalesce((select jsonb_agg(jsonb_build_object('id',r.id,'name',r.name,'score',r.score)
            order by r.score desc,r.reached_at,r.id) from ranks r where r.district=d.id),'[]'::jsonb),
       'score',coalesce((select r.score from ranks r where r.district=d.id and r.id=me.company),0),
       'mine',coalesce(m.points,0),'counts',coalesce(m.counts,array[0,0,0,0])
     ) order by d.id)
     from generate_series(1,3) d(id)
     left join estate_online.victories v on v.district=d.id and v.week_start=monday-7
     left join estate_online.battle_scores m on m.week_start=monday and m.district=d.id and m.player=me.id)
 ));
end $$;

create function public.estate_battle(op text,args jsonb default '{}') returns jsonb
language sql security invoker set search_path='' as $$select estate_online.battle(op,args)$$;
revoke all on function estate_online.battle(text,jsonb),public.estate_battle(text,jsonb) from public,anon;
grant execute on function estate_online.battle(text,jsonb),public.estate_battle(text,jsonb) to authenticated;
