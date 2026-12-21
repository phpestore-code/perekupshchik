-- Contract answers are settled in the same transaction as the existing timed job.
create table estate_online.assignments(
 player bigint primary key references estate_online.players on delete cascade,
 due timestamptz not null, kind int not null check(kind between 1 and 3),
 a int not null, b int not null, answer int, bonus int, completed_at timestamptz,
 successes int not null default 0, earned bigint not null default 0
);
create table estate_online.project_receipts(
 id bigint generated always as identity primary key,
 player bigint not null references estate_online.players on delete cascade,
 company bigint not null, title text not null, district int not null,
 shares int not null, paid_at timestamptz not null default clock_timestamp()
);
create index receipts414 on estate_online.project_receipts(player,id desc);
alter table estate_online.assignments enable row level security;
alter table estate_online.project_receipts enable row level security;
revoke all on estate_online.assignments,estate_online.project_receipts from public,anon,authenticated;

create function estate_online.receipt414() returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into estate_online.project_receipts(player,company,title,district,shares)
 select old.id,c.id,c.name,coalesce(c.site,1),old.contribution from estate_online.companies c where c.id=old.company;
 insert into estate_online.mail(owner,channel,body) values(old.id,'jobs','Дом сдан · выплата '||(old.contribution*65000)||' ₽ · прибыль '||(old.contribution*15000)||' ₽');
 return new;
end$$;
revoke all on function estate_online.receipt414() from public,anon,authenticated;
create trigger record414 after update of contribution on estate_online.players
 for each row when(old.contribution>0 and new.contribution=0) execute function estate_online.receipt414();

create function estate_online.career(op text,args jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare
 me estate_online.players; task estate_online.assignments; state jsonb;
 k int; x int; y int; prize int; expected int; response int;
begin
 if auth.uid() is null then raise exception 'Войди в аккаунт'; end if;
 perform pg_advisory_xact_lock(4800048);
 select * into me from estate_online.players where account=auth.uid();
 if op='contract' then
  k:=(args->>'kind')::int;
  if k is null or k not between 1 and 3 or me.id is null then raise exception 'Выбери задание';end if;
  state:=estate_online.hub('start','{}');
  x:=case k when 1 then 1+floor(random()*3)::int when 2 then 25+floor(random()*46)::int else 10+floor(random()*21)::int end;
  y:=case k when 1 then 0 when 2 then 80+floor(random()*41)::int else 1+floor(random()*5)::int end;
  insert into estate_online.assignments(player,due,kind,a,b)
   select pl.id,pl.deadline,k,x,y from estate_online.players pl where pl.id=me.id
   on conflict(player) do update set due=excluded.due,kind=excluded.kind,a=excluded.a,b=excluded.b,answer=null,bonus=null,completed_at=null;
 elsif op='answer' then
  response:=(args->>'value')::int;
  update estate_online.assignments set answer=response where player=me.id and due=me.deadline and due=(args->>'due')::timestamptz
   and answer is null and response between 1 and 20000000;
  if not found then raise exception 'Обнови задание. Ответ уже принят или показ завершён';end if;
  state:=estate_online.hub('state','{}');
 else
  if op='finish' then
   select * into task from estate_online.assignments where player=me.id and due=me.deadline and completed_at is null;
   if found then
    expected:=case task.kind when 1 then task.a when 2 then task.a*task.b*1000 else (task.a-task.b)*100000 end;
    prize:=case when expected=task.answer then (array[5000,10000,15000])[task.kind] else 0 end;
    update estate_online.assignments set completed_at=clock_timestamp(),bonus=prize,earned=earned+prize,successes=successes+case when prize>0 then 1 else 0 end where player=me.id;
    if prize>0 then
     perform set_config('estate.action','claim',true);
     update estate_online.players set cash=cash+prize where id=me.id;
    end if;
   end if;
  end if;
  -- hub rejects early and duplicate finishes, rolling back any bonus too.
  state:=estate_online.hub(op,args);
 end if;
 if state ? 'new' then return state;end if;
 select * into strict me from estate_online.players where account=auth.uid();
 select * into task from estate_online.assignments where player=me.id;
 return state||jsonb_build_object(
 'assignment',case when task.due=me.deadline then jsonb_build_object('kind',task.kind,'a',task.a,'b',task.b,'due',task.due,'answer',task.answer) end,
 'career',jsonb_build_object('wins',coalesce(task.successes,0),'earned',coalesce(task.earned,0)),
 'result414',case when op='finish' then jsonb_build_object('bonus',coalesce(prize,0),'expected',expected,'kind',task.kind,'answer',task.answer) end,
 'crew',coalesce((select jsonb_object_agg(pl.id,pl.contribution) from estate_online.players pl where pl.company=me.company),'{}'::jsonb),
 'receipts',coalesce((select jsonb_agg(q) from (select r.title,r.district,r.shares,r.paid_at from estate_online.project_receipts r where r.player=me.id order by r.id desc limit 10) q),'[]'::jsonb)
 );
end$$;
create function public.estate_career(op text,args jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select estate_online.career(op,args)$$;
revoke all on function estate_online.career(text,jsonb),public.estate_career(text,jsonb) from public,anon;
grant execute on function estate_online.career(text,jsonb),public.estate_career(text,jsonb) to authenticated;
