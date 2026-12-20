create schema estate_online;
revoke all on schema estate_online from public, anon, authenticated;
grant usage on schema estate_online to authenticated;
create table estate_online.players(
 id bigint generated always as identity primary key,
 account uuid unique not null references auth.users(id) on delete cascade,
 nick text not null check(nick ~ '^[A-Za-zА-Яа-яЁё0-9_]{3,18}$'),
 cash bigint not null default 100000 check(cash>=0),
 jobs int not null default 0,
 deadline timestamptz
);
create unique index nick_unique on estate_online.players(lower(nick));
create table estate_online.homes(
 id bigint generated always as identity primary key,
 owner bigint not null references estate_online.players on delete cascade,
 kind int not null check(kind between 1 and 3),
 paid timestamptz not null default now(), price int check(price between 100000 and 20000000)
);
create index homes_owner on estate_online.homes(owner);
create index homes_price on estate_online.homes(price) where price is not null;
alter table estate_online.players enable row level security;
alter table estate_online.homes enable row level security;
revoke all on all tables in schema estate_online from public, anon, authenticated;

create function estate_online.play(op text, args jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare
 u uuid:=auth.uid();
 p estate_online.players;
 h estate_online.homes;
 k integer;
 cost integer;
 t timestamptz;
 income bigint;
begin
 if u is null then raise exception 'Войди в игру'; end if;
 if op <> 'state' then perform pg_advisory_xact_lock(4800048); end if;
 t:=clock_timestamp();
 if op='create' then
   if coalesce(args->>'nick','') !~ '^[A-Za-zА-Яа-яЁё0-9_]{3,18}$' then raise exception 'Ник должен содержать от 3 до 18 букв, цифр или знаков _'; end if;
   insert into estate_online.players(account,nick) values(u,args->>'nick') on conflict(account) do nothing;
 end if;
 select * into p from estate_online.players where account=u;
 if not found then return '{"new":true}'::jsonb; end if;
 case op
 when 'state','create' then null;
 when 'start' then
   if p.deadline is not null then raise exception 'Заказ уже принят'; end if;
   update estate_online.players set deadline=t+interval '15 seconds' where id=p.id;
 when 'finish' then
   if p.deadline is null or p.deadline>t then raise exception 'Заказ ещё не готов или уже оплачен'; end if;
   update estate_online.players set deadline=null,cash=cash+50000,jobs=jobs+1 where id=p.id;
 when 'buy' then
   k:=(args->>'kind')::int;
   cost:=(array[1200000,2200000,3900000])[k];
   if cost is null or cost>p.cash then raise exception 'Недостаточно денег'; end if;
   insert into estate_online.homes(owner,kind,paid) values(p.id,k,t);
   update estate_online.players set cash=cash-cost where id=p.id;
 when 'rent' then
   select sum(least(1440,floor(extract(epoch from (t-paid))/60))*(array[18000,36000,70000])[kind]) into income from estate_online.homes where owner=p.id;
   if coalesce(income,0)<=0 then raise exception 'Подожди полную минуту'; end if;
   update estate_online.homes set paid=t-mod(extract(epoch from (t-paid)),60)*interval '1 second' where owner=p.id;
   update estate_online.players set cash=cash+income where id=p.id;
 when 'list','cancel','trade' then
   select * into h from estate_online.homes where id=(args->>'id')::bigint;
   if not found then raise exception 'Объект недоступен'; end if;
   cost:=(args->>'price')::int;
   if op='trade' then
     if h.owner=p.id or h.price is null or cost is distinct from h.price or h.owner is distinct from (args->>'seller')::bigint then raise exception 'Объявление изменилось. Обнови рынок'; end if;
     if p.cash<cost then raise exception 'Недостаточно денег'; end if;
     update estate_online.players set cash=cash+cost where id=h.owner;
     update estate_online.players set cash=cash-cost where id=p.id;
     update estate_online.homes set price=null,owner=p.id,paid=t where id=h.id;
   else
     if h.owner<>p.id then raise exception 'Это чужой объект'; end if;
     if op='list' and (cost is null or cost not between 100000 and 20000000) then raise exception 'Цена от 100 тысяч до 20 млн ₽'; end if;
     update estate_online.homes set price=case when op='list' then cost end where id=h.id;
   end if;
 else raise exception 'Неизвестная команда';
 end case;
 return (select jsonb_build_object('id',a.id,'nick',a.nick,'cash',a.cash,'jobs',a.jobs,
 'left',case when a.deadline is not null then greatest(0,ceil(extract(epoch from (a.deadline-t)))) end,
 'homes',coalesce((select jsonb_agg(jsonb_build_object('id',b.id,'kind',b.kind,'price',b.price,'rent',least(1440,floor(extract(epoch from (t-b.paid))/60))*(array[18000,36000,70000])[b.kind]) order by b.id) from estate_online.homes b where b.owner=a.id),'[]'),
 'market',coalesce((select jsonb_agg(m) from (select b.id,b.kind,b.price,b.owner,s.nick from estate_online.homes b join estate_online.players s on s.id=b.owner where b.price is not null and b.owner<>a.id order by b.price,b.id limit 50)m),'[]'),
 'top',(select jsonb_agg(l) from (select nick,jobs from estate_online.players order by jobs desc,id limit 10)l))
 from estate_online.players a where a.id=p.id);
exception when unique_violation then raise exception 'Этот ник занят';
end $$;
create function public.estate_play(op text,args jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select estate_online.play(op,args)$$;
revoke all on function estate_online.play(text,jsonb),public.estate_play(text,jsonb) from public,anon;
grant execute on function estate_online.play(text,jsonb),public.estate_play(text,jsonb) to authenticated;
