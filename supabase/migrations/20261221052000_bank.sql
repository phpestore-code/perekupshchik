do $$begin
 if (select md5(prosrc) from pg_proc where oid='estate_online.gateway5(text,jsonb,text)'::regprocedure) is distinct from '8a1c7d76d1e32e8334481cbe8ec4879f' then raise exception 'Изменена версия сервера';end if;
end$$;
create sequence estate_online.series52 start 710000001001;
create table estate_online.cards52(
 player bigint references estate_online.players on delete cascade, kind int check(kind between 1 and 3),
 num text unique not null default nextval('estate_online.series52')::text, locked boolean not null default false,
 primary key(player,kind));
create table estate_online.deposits52(
 player bigint primary key references estate_online.players on delete cascade, principal bigint not null,
 due timestamptz not null, profit bigint not null);
create table estate_online.receipts52(
 player bigint references estate_online.players on delete cascade, token uuid, primary key(player,token));
alter table estate_online.cards52 enable row level security;
alter table estate_online.deposits52 enable row level security;
alter table estate_online.receipts52 enable row level security;
revoke all on estate_online.cards52,estate_online.deposits52,estate_online.receipts52 from public,anon,authenticated;
revoke all on sequence estate_online.series52 from public,anon,authenticated;
create function estate_online.caption52() returns trigger language plpgsql set search_path='' as $$
begin
 if new.channel='bank' and new.delta is not null then
 new.body:=coalesce(nullif(current_setting('estate.caption',true),''),case current_setting('estate.action',true)
 when 'repay' then 'Платёж по кредиту' when 'unit' then 'Новостройка' else new.body end);
 end if;
 return new;
end$$;
create trigger caption52 before insert on estate_online.mail for each row execute function estate_online.caption52();
create function estate_online.move52(who bigint,n bigint,txt text) returns void language plpgsql set search_path='' as $$
begin
 perform set_config('estate.caption',txt,true);
 update estate_online.players set cash=cash+n where id=who and cash+n>=0;
 if not found then raise exception 'Проверь баланс';end if;
 perform set_config('estate.caption','',true);
end$$;
create function estate_online.assets52(uid bigint) returns table(asset52 bigint,kind52 int,value52 bigint) language sql stable set search_path='' as $$
 select h.id,h.kind::int,least(coalesce(h.bought,c.prices[h.kind]),c.prices[h.kind])::bigint
 from estate_online.homes h cross join estate_online.config5 c where h.owner=uid and h.price is null
 and not exists(select from estate_online.auctions a where a.home_id=h.id)
 and not exists(select from estate_online.leases51 x where x.asset=h.id and x.phase<>'done')
 and not exists(select from estate_online.loans5 l where l.asset=h.id and not l.closed)
$$;
create function estate_online.bank52(op text,j jsonb,uid bigint) returns jsonb language plpgsql set search_path='' as $$
declare
 me estate_online.players; other estate_online.players; d estate_online.deposits52;
 n bigint:=(j->>'amount')::bigint; k int:=(j->>'kind')::int; t int:=(j->>'term')::int; val bigint; score int; bp int;
begin
 select * into strict me from estate_online.players where id=uid;
 if op='find52' or op='send52' then
  select * into other from estate_online.players where id=case when j->>'by'='card' then
    (select player from estate_online.cards52 where num=j->>'target' and not locked)
    else (j->>'target')::bigint end;
  if not found or other.id=uid then raise exception 'Проверь получателя или номер карты';end if;
  if op='find52' then return jsonb_build_object('id',other.id,'nick',other.nick);end if;
 end if;
 if op='page52' then return null;end if;
 insert into estate_online.receipts52 values(uid,(j->>'token')::uuid);
 case op
 when 'block52','renew52' then
  update estate_online.cards52 set locked=case when op='renew52' then false else (j->>'lock')::boolean end,
   num=case when op='renew52' then nextval('estate_online.series52')::text else num end
   where player=uid and num=j->>'num';
  if not found then raise exception 'Карта обновлена';end if;
 when 'premium52' then
  if me.jobs<60 then raise exception 'Нужен уровень 7';end if;
  insert into estate_online.cards52(player,kind) values(uid,3);
  perform estate_online.move52(uid,-50000,'Выпуск Премьер');
 when 'send52' then
  if other.id is distinct from (j->>'id')::bigint or coalesce(n,0) not between 1 and 1000000000 then raise exception 'Проверь сумму и получателя';end if;
  if not exists(select from estate_online.cards52 where player=uid and kind in (1,3) and not locked) then raise exception 'Разблокируй дебетовую карту';end if;
  perform estate_online.move52(uid,-n,'Перевод · '||other.nick);
  perform estate_online.move52(other.id,n,'Перевод · '||me.nick);
 when 'deposit52' then
  if coalesce(n,0) not between 1000 and 1000000000 or coalesce(t,0) not in (7,14,30) then raise exception 'Проверь условия вклада';end if;
  insert into estate_online.deposits52 values(uid,n,now()+make_interval(days=>t),n*t*(case t when 7 then 6 when 14 then 10 else 14 end)/10000);
  perform estate_online.move52(uid,-n,'Открытие вклада');
 when 'close52' then
  delete from estate_online.deposits52 where player=uid and due=(j->>'due')::timestamptz returning * into d;
  if not found then raise exception 'Вклад уже закрыт';end if;
  perform estate_online.move52(uid,d.principal+case when now()>=d.due then d.profit else 0 end,'Закрытие вклада');
 when 'borrow52' then
  insert into estate_online.panel5(player) values(uid) on conflict do nothing;
  select rating into score from estate_online.panel5 where player=uid;
  select value52 into val from estate_online.assets52(uid) where asset52=(j->>'asset')::bigint;
  if val is null or coalesce(n,0) not between 10000 and least(100000000,val*6/10) then raise exception 'Нужен свободный объект. Лимит до 60%% оценки';end if;
  if exists(select from estate_online.loans5 where player=uid and not closed) then raise exception 'Сначала погаси долг';end if;
  if coalesce(k,0) not in (4,5) or coalesce(t,0) not in (10,20,30,45,60) or (k=5 and t<>20) then raise exception 'Проверь срок';end if;
  bp:=case when k=5 then 40 when score>=700 then 15 when score>=500 then 21 else 30 end;
  if bp is distinct from (j->>'bp')::int then raise exception 'Ставка изменилась';end if;
  if k=5 then
   insert into estate_online.cards52(player,kind) values(uid,2) on conflict do nothing;
   if exists(select from estate_online.cards52 where player=uid and kind=2 and locked) then raise exception 'Карта заблокирована';end if;
  end if;
  insert into estate_online.loans5(player,asset,plan,total,term) values(uid,(j->>'asset')::bigint,k,n+(n*t*bp+9999)/10000,t);
  perform estate_online.move52(uid,n,case k when 4 then 'Кредит под залог' else 'Кредитная карта' end);
 else raise exception 'Недоступная операция';
 end case;
 return null;
end$$;
revoke all on function estate_online.caption52(),estate_online.move52(bigint,bigint,text),estate_online.bank52(text,jsonb,bigint),estate_online.assets52(bigint) from public,anon,authenticated;
create or replace function estate_online.gateway5(op text,args jsonb,api text) returns jsonb language plpgsql security definer set search_path='' as $$
declare
 me estate_online.players; access5 estate_online.panel5; cfg estate_online.config5; boss boolean; priv boolean;
 s jsonb; extra jsonb; pr estate_online.promo5; span5 interval; cnt int; mode5 text:=op; found52 jsonb; cb int;
begin
 if auth.uid() is null or op is null or api is null or args is null then raise exception 'Войди в игру';end if;
 perform pg_advisory_xact_lock(4800048);
 select * into me from estate_online.players where account=auth.uid();
 select * into access5 from estate_online.panel5 where player=me.id;
 select exists(select from estate_online.controls where player=me.id and creator) into boss;
 priv:=boss or coalesce('review'=any(access5.rights),false);
 if access5.blocked and not boss then
  if api='world' and op='state' then return jsonb_build_object('halt','Доступ ограничен · '||access5.reason);end if;
  raise exception 'Доступ к игре ограничен';
 end if;
 select * into cfg from estate_online.config5;
 if cfg.starts<=now() and cfg.ends>now() then
  if api='world' and op='state' then return jsonb_build_object('halt','Техработы до '||to_char(cfg.ends at time zone 'Europe/Moscow','HH24:MI')||' МСК · '||cfg.notice);end if;
  raise exception 'Идут техработы';
 end if;
 if cfg.ends<=now() then
  if cfg.pause then
   span5:=cfg.ends-cfg.starts;
   update estate_online.assignments set due=due+span5 where due>cfg.starts and completed_at is null;
   update estate_online.players set deadline=deadline+span5 where deadline>cfg.starts;
   update estate_online.auctions set ends_at=ends_at+span5 where ends_at>cfg.starts;
   update estate_online.missions set ready_at=ready_at+span5 where ready_at>cfg.starts;
   update estate_online.sites5 set ready=ready+span5 where not delivered and ready>cfg.starts;
   update estate_online.loans5 set started=started+span5 where not closed;
   update estate_online.jobs51 set ends=ends+span5 where phase='active' and ends>cfg.starts;
   update estate_online.leases51 set started=started+span5,ends=ends+span5 where phase='active' and ends>cfg.starts;
   update estate_online.jobs51 set offer_end=offer_end+span5 where phase='offer' and offer_end>cfg.starts;
   update estate_online.leases51 set offer_end=offer_end+span5 where phase='offer' and offer_end>cfg.starts;
  end if;
  update estate_online.config5 set starts=null,ends=null,pause=false,notice=null returning * into cfg;
 end if;
 if left(op,3)='adm' and (not priv or api<>'world') then raise exception 'Нет доступа';end if;
 if op='resolve' and not boss then raise exception 'Нет доступа';end if;
 perform estate_online.tick5();
 perform estate_online.tick51();
 if api<>'world' then
  case api
  when 'play' then return estate_online.play(op,args);
  when 'social' then return estate_online.social(op,args);
  when 'battle' then return estate_online.battle(op,args);
  when 'phone' then return estate_online.phone(op,args);
  when 'hub' then return estate_online.hub(op,args);
  when 'career' then return estate_online.career(op,args);
  else raise exception 'Нет доступа';end case;
 end if;
 if me.id is null and op not in ('state','create') then raise exception 'Создай профиль';end if;
 perform set_config('estate.action',op,true);
 if op='debit52' then
  insert into estate_online.cards52(player,kind) values(me.id,1);
  mode5:='state';
 elsif left(op,3)='adm' then
  extra:=estate_online.admin5(substr(op,4),args,me,boss,coalesce(access5.rights,'{}'));
  mode5:='state';
 elsif right(op,2)='52' then
  found52:=estate_online.bank52(op,args,me.id);
  mode5:='state';
 elsif op='unit' and (args->>'plan')::int=3 then raise exception 'Кредит доступен только под залог в Сберегай';
 elsif right(op,2)='51' then
  perform estate_online.action51(op,args,me.id);
  mode5:='state';
 elsif op='redeem' then
  update estate_online.promo5 set stock=stock-1 where code=upper(btrim(args->>'code')) and stock>0 and until>now() returning * into pr;
  if not found then raise exception 'Код не действует';end if;
  insert into estate_online.used5 values(pr.code,me.id);
  update estate_online.players set cash=cash+pr.amount where id=me.id;
  insert into estate_online.mail(owner,channel,body) values(me.id,'gov','Промокод '||pr.code||' · +'||pr.amount||' ₽');
  mode5:='state';
 elsif op='appeal' then
  update estate_online.penalty5 set appeal=btrim(args->>'body') where player=me.id and id=(args->>'id')::bigint and appeal is null and length(btrim(args->>'body')) between 3 and 240;
  if not found then raise exception 'Обжалование недоступно';end if;
  mode5:='state';
 elsif op in ('land','design','publish','unit','repay') then
  perform estate_online.build5(op,args,me);mode5:='state';
 elsif op='buy' and cfg.prices[(args->>'kind')::int] is distinct from (args->>'expected')::int then raise exception 'Цена изменилась. Обнови рынок';
 elsif op='tax' and (select cfg.taxes[kind] from estate_online.homes where id=(args->>'id')::bigint) is distinct from (args->>'expected')::int then raise exception 'Налог изменился. Обнови кабинет';
 end if;
 s:=estate_online.career(mode5,case when mode5='state' then '{}'::jsonb else args end);
 if s ? 'new' then return s;end if;
 if op in ('repair','buy') then
  select max(kind) into cb from estate_online.cards52 where player=me.id and not locked and kind in (1,3);
  if cb is not null then
   perform estate_online.move52(me.id,(case when op='buy' then cfg.prices[(args->>'kind')::int] else 150000 end)::bigint*cb/100,'Кешбэк · '||cb||'%');
   s:=jsonb_set(s,'{cash}',to_jsonb((select cash from estate_online.players where id=me.id)));
  end if;
 end if;
 select * into strict me from estate_online.players where account=auth.uid();
 insert into estate_online.attendance5 values(date_trunc('minute',now()),(s->>'online')::int) on conflict(t) do update set n=greatest(estate_online.attendance5.n,excluded.n) where estate_online.attendance5.n<excluded.n;
 if priv then select count(*) into cnt from estate_online.flags where verdict is null;end if;
 return (s-'flags'-'creator'-'staff')||jsonb_build_object('bank52',jsonb_build_object(
 'recipient',found52,
 'cards',coalesce((select jsonb_agg(c order by c.kind) from estate_online.cards52 c where player=me.id),'[]'),
 'deposit',(select to_jsonb(d) from estate_online.deposits52 d where player=me.id),
 'assets',coalesce((select jsonb_agg(a) from estate_online.assets52(me.id) a),'[]'),
 'recent',coalesce((select jsonb_agg(r) from (select body,delta,at from estate_online.mail where owner=me.id and channel='bank' and delta<>0 order by id desc limit 3)r),'[]'),
 'transfers',coalesce((select jsonb_agg(r) from (select body,delta,at from estate_online.mail where owner=me.id and channel='bank' and delta<>0 and body like 'Перевод%' order by id desc limit 2)r),'[]'),
 'rows',case when op='page52' then coalesce((select jsonb_agg(r) from (select body,delta,at from estate_online.mail where owner=me.id and channel='bank' and delta<>0 and
 case args->>'filter' when '1' then delta>0 when '2' then delta<0 when '3' then body like 'Перевод%' else true end
 order by id desc limit 11 offset least(100000,greatest(0,(args->>'offset')::int)))r),'[]') end),
 'city51',estate_online.data51(me.id),'staff',priv,'creator',boss,'rights',case when priv then access5.rights end,'pending',cnt,'admin',extra,
 'rates',jsonb_build_object('wage',cfg.wage,'active',me.wage5,'prices',cfg.prices,'taxes',cfg.taxes),
 'tech',case when cfg.starts is not null then jsonb_build_object('start',cfg.starts,'text',cfg.notice,'end',cfg.ends) end,
 'rating',coalesce((select rating from estate_online.panel5 where player=me.id),740),
 'penalties',coalesce((select jsonb_agg(q) from (select * from estate_online.penalty5 where player=me.id order by id desc limit 10)q),'[]'),
 'loans',coalesce((select jsonb_agg(q) from (select l.*,u.num,u.price,coalesce(u.kind,h.kind) as kind,least(l.term,greatest(1,floor(extract(epoch from (now()-l.started))/86400)::int,floor(l.paid::numeric*l.term/l.total)::int+1)) as step,
 greatest(0,floor(extract(epoch from (now()-l.started))/86400)::int-floor(l.paid::numeric*l.term/l.total)::int) as overdue from estate_online.loans5 l left join estate_online.units5 u on u.id=l.unit left join estate_online.homes h on h.id=l.asset where l.player=me.id order by l.id desc limit 12)q),'[]'),
 'forced',coalesce((select jsonb_agg(auction) from estate_online.loans5 where auction is not null and not closed),'[]'),
 'flatIds',coalesce((select jsonb_agg(u.asset) from estate_online.units5 u join estate_online.homes h on h.id=u.asset where h.owner=me.id or h.price is not null or exists(select from estate_online.auctions a where a.home_id=h.id)),'[]'),
 'sites',coalesce((select jsonb_agg(q) from (select z.id,z.title,z.zone,z.floors,z.style,z.yard,z.layout,z.developer,z.stage,z.ready,z.listed,z.delivered,
 case when z.developer=me.id then z.cost end as cost,case when z.developer=me.id then z.revenue end as revenue,
 (select count(*) from estate_online.units5 u where u.site=z.id and u.buyer is null) as available from estate_online.sites5 z where z.listed or z.developer=me.id order by z.id desc)q),'[]'),
 'units',coalesce((select jsonb_agg(q) from (select u.id,u.num,u.kind,u.price,u.site,u.asset,(u.buyer=me.id) as mine from estate_online.units5 u join estate_online.sites5 z on z.id=u.site where u.buyer=me.id or (u.buyer is null and z.listed) order by u.id)q),'[]'));
exception when unique_violation then raise exception 'Повторная операция или занятый код';
end$$;
