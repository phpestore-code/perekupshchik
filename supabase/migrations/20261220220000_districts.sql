-- 4.12 Preserve current competition, payouts and historical ids.
alter table estate_online.missions drop constraint missions_district_check,
 add constraint missions_district_check check(district between 1 and 7);
alter table estate_online.battle_scores drop constraint battle_scores_district_check,
 add constraint battle_scores_district_check check(district between 1 and 7);
alter table estate_online.companies add column site smallint check(site between 1 and 7);
create table estate_online.skyline(
 company bigint not null, name text not null, district smallint not null check(district between 1 and 7),
 buildings int not null default 1, primary key(company,district)
);
alter table estate_online.skyline enable row level security;
revoke all on estate_online.skyline from public,anon,authenticated;
-- All clients use the same ten-part construction contract.
create function estate_online.finish_site() returns trigger language plpgsql set search_path='' as $$
begin
 insert into estate_online.skyline as s(company,name,district)
 values(new.id,new.name,coalesce(new.site,1))
 on conflict(company,district) do update set buildings=s.buildings+1;
 new.site:=null;
 return new;
end $$;
revoke all on function estate_online.finish_site() from public,anon,authenticated;
create trigger record_site before update of completed on estate_online.companies
 for each row when (new.completed>old.completed) execute function estate_online.finish_site();

-- District specialities: one or two featured contracts per district.
create function estate_online.specialty(zone int,job int) returns int
language sql immutable set search_path='' as $$
 select (array[[0,10,0,0],[10,0,0,0],[0,0,10,0],[10,10,0,0],[0,0,0,10],[10,0,0,10],[0,0,10,10]])[zone][job]
$$;
revoke all on function estate_online.specialty(int,int) from public,anon,authenticated;
create or replace function estate_online.battle(op text,args jsonb) returns jsonb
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

 if op='build' then
   area:=(args->>'district')::int;
   update estate_online.companies c set site=coalesce(c.site,area,1)
    from estate_online.players pl where pl.account=uid and c.id=pl.company
     and (area is null or c.site is null or c.site=area);
   if not found then raise exception 'Проверь компанию и район стройки'; end if;
 end if;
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
   if area is null or area not between 1 and 7 or kind is null or kind not between 0 and 3 then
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
     select monday,active_task.district,me.id,c.id,c.name,40+kind*20+estate_online.specialty(active_task.district,kind+1),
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
   'site',(select site from estate_online.companies where id=me.company),
   'prestige',me.prestige,'bonus',rate,'locked',barred,
   'active',(select jsonb_build_object('district',m.district,'task',m.task,
     'left',greatest(0,ceil(extract(epoch from (m.ready_at-stamp)))))
     from estate_online.missions m where m.player=me.id),
   'rewards',coalesce((select jsonb_agg(jsonb_build_object(
       'id',r.id,'district',r.district,'name',v.name,'amount',120000,'week',r.week_start,
       'mine',(select points from estate_online.battle_scores z where z.week_start=r.week_start and z.player=me.id and z.district=r.district)) order by r.id)
     from estate_online.battle_rewards r join estate_online.victories v using(week_start,district)
     where r.player=me.id and r.claimed_at is null),'[]'::jsonb),
   'districts',(with ranks as (
      select s.district,s.company as id,max(s.name) as name,sum(s.points) as score,max(s.reached) as reached_at
       from estate_online.battle_scores s where s.week_start=monday group by s.district,s.company
     )
     select jsonb_agg(jsonb_build_object(
       'id',d.id,'owner',v.name,'ownerId',v.company,
       'boost',(select jsonb_agg(estate_online.specialty(d.id,k) order by k) from generate_series(1,4) k),
       'skyline',coalesce((select jsonb_agg(jsonb_build_object('name',s.name,'count',s.buildings) order by s.buildings desc,s.company) from estate_online.skyline s where s.district=d.id),'[]'::jsonb),
       'history',coalesce((select jsonb_agg(h order by h.week desc) from
         (select w.week_start as week,w.name from estate_online.victories w where w.district=d.id order by w.week_start desc limit 8) h),'[]'::jsonb),
       'leaders',coalesce((select jsonb_agg(jsonb_build_object('id',r.id,'name',r.name,'score',r.score)
            order by r.score desc,r.reached_at,r.id) from ranks r where r.district=d.id),'[]'::jsonb),
       'score',coalesce((select r.score from ranks r where r.district=d.id and r.id=me.company),0),
       'mine',coalesce(m.points,0),'counts',coalesce(m.counts,array[0,0,0,0])
     ) order by d.id)
     from generate_series(1,7) d(id)
     left join estate_online.victories v on v.district=d.id and v.week_start=monday-7
     left join estate_online.battle_scores m on m.week_start=monday and m.district=d.id and m.player=me.id)
 ));
end $$;

