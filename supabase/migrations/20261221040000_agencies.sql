-- 5.1. Separate player-run agencies from existing district teams.
create table estate_online.agencies51(
 boss bigint primary key references estate_online.players on delete cascade,
 title text not null, zones integer[] not null, promoted timestamptz, spend bigint default 3000000, sales bigint default 0
);
create unique index agency_name51 on estate_online.agencies51(lower(title));
create table estate_online.jobs51(
 id bigint generated always as identity primary key,
 boss bigint not null references estate_online.agencies51 on delete cascade,
 role51 int not null, wage int not null, phase text not null default 'open',
 worker bigint references estate_online.players, offer_end timestamptz, ends timestamptz,
 progress integer default 0, asset bigint, fee bigint default 0, bonus bigint default 0, salary int default 0, earned bigint default 0
);
create unique index worker51 on estate_online.jobs51(worker) where phase='active';
create unique index broker51 on estate_online.jobs51(asset) where phase='active';
create table estate_online.leases51(
 id bigint generated always as identity primary key,
 landlord bigint not null references estate_online.players,
 asset bigint not null, rate51 int not null, phase text default 'open',
 tenant bigint references estate_online.players, offer_end timestamptz, started timestamptz, ends timestamptz,
 paid int default 0, deposit int default 0, returned int default 0, owed int default 0, minutes int default 0
);
create unique index asset51 on estate_online.leases51(asset) where phase<>'done';
create unique index tenant51 on estate_online.leases51(tenant) where phase='active';
create table estate_online.requests51(
 kind text not null, ad bigint not null, player bigint references estate_online.players on delete cascade,
 note text not null, primary key(kind,ad,player)
);
alter table estate_online.agencies51 enable row level security;
alter table estate_online.jobs51 enable row level security;
alter table estate_online.leases51 enable row level security;
alter table estate_online.requests51 enable row level security;
revoke all on estate_online.agencies51,estate_online.jobs51,estate_online.leases51,estate_online.requests51 from public,anon,authenticated;

create function estate_online.cash51(who bigint,delta51 bigint,txt text) returns void language plpgsql set search_path='' as $$
begin
 if delta51<>0 then
  update estate_online.players set cash=cash+delta51 where id=who and cash+delta51>=0;
  if not found then raise exception 'Недостаточно денег на основном счёте';end if;
 end if;
 insert into estate_online.mail(owner,channel,body) values(who,'jobs',txt||case when delta51=0 then '' else ' · '||delta51||' ₽' end);
end$$;
create function estate_online.guard51() returns trigger language plpgsql set search_path='' as $$
declare a bigint;
begin
 if tg_table_name='homes' then a:=new.id;else a:=new.home_id;end if;
 if exists(select from estate_online.leases51 where asset=a and phase<>'done') then raise exception 'Сначала закрой аренду с игроком';end if;
 return new;
end$$;
create trigger home51 before update of price,owner,leased on estate_online.homes for each row execute function estate_online.guard51();
create trigger lot51 before insert on estate_online.auctions for each row execute function estate_online.guard51();

create function estate_online.broker51() returns trigger language plpgsql set search_path='' as $$
declare j estate_online.jobs51; commission bigint;
begin
 select * into j from estate_online.jobs51 where asset=old.id and phase='active' and boss=old.owner;
 if not found then return new; end if;
 update estate_online.jobs51 set asset=null where id=j.id;
 if new.owner<>old.owner and new.owner<>j.worker and old.price is not null and new.bought>0 and j.ends>clock_timestamp() then
  commission:=new.bought*3/100;
  perform estate_online.cash51(j.boss,-commission,'Комиссия риелтора · объект №'||old.id);
  perform estate_online.cash51(j.worker,commission,'Продажа объекта №'||old.id);
  update estate_online.jobs51 set fee=fee+commission where id=j.id;
  update estate_online.agencies51 set sales=sales+new.bought,spend=spend+commission where boss=j.boss;
 end if;
 return new;
end$$;
create trigger deal51 after update of owner,price on estate_online.homes for each row execute function estate_online.broker51();

-- Count only server-completed viewings. The third one releases the reserved salary.
create function estate_online.work51() returns trigger language plpgsql set search_path='' as $$
declare j estate_online.jobs51; pay int;
begin
 if exists(select from estate_online.leases51 where tenant=new.id and phase='active' and ends>clock_timestamp() and owed=0) then
  new.cash:=new.cash+new.wage5/10;
 end if;
 select * into j from estate_online.jobs51 where worker=new.id and phase='active' and ends>clock_timestamp() and progress<3;
 if not found then return new;end if;
 if j.role51=2 and not exists(select from estate_online.assignments where player=new.id and kind=2 and due=old.deadline and bonus>0) then return new;end if;
 pay:=case when j.progress=2 then j.wage else 0 end;
 update estate_online.jobs51 set progress=progress+1,salary=pay,earned=earned+30000 where id=j.id;
 perform estate_online.cash51(j.boss,30000,'Выполнено задание агентства №'||j.id);
 update estate_online.agencies51 set sales=sales+30000,spend=spend+pay where boss=j.boss;
 if pay>0 then
  new.cash:=new.cash+pay;
  insert into estate_online.mail(owner,channel,body) values(new.id,'jobs','План выполнен · оклад +'||pay||' ₽');
 end if;
 return new;
end$$;
create trigger shift51 before update of jobs on estate_online.players for each row when (new.jobs>old.jobs) execute function estate_online.work51();

create function estate_online.settle51(lid bigint,finish boolean) returns void language plpgsql set search_path='' as $$
declare l estate_online.leases51; total int; available bigint; taken int; outstanding int; back51 int;
begin
 select * into l from estate_online.leases51 where id=lid and phase='active';
 if not found then return;end if;
 total:=least(30,1+floor(extract(epoch from (clock_timestamp()-l.started))/60)::int);
 select cash into available from estate_online.players where id=l.tenant;
 if total*l.rate51>l.paid+available+l.deposit then
  total:=floor((l.paid+available+l.deposit)::numeric/l.rate51)::int;
  finish:=true;
 end if;
 taken:=least(available,greatest(0,total*l.rate51-l.paid));
 outstanding:=total*l.rate51-l.paid-taken;
 if taken>0 then
  perform estate_online.cash51(l.tenant,-taken,'Аренда · объект №'||l.asset);
  perform estate_online.cash51(l.landlord,taken,'Платёж жильца · объект №'||l.asset);
 end if;
 if finish or clock_timestamp()>=l.ends or outstanding>=l.deposit then
  back51:=greatest(0,l.deposit-outstanding);
  perform estate_online.cash51(l.tenant,back51,'Выезд · возврат залога');
  perform estate_online.cash51(l.landlord,l.deposit-back51,'Договор закрыт · из залога');
  update estate_online.leases51 set phase='done',minutes=total,paid=paid+taken+deposit-back51,returned=back51,owed=greatest(0,outstanding-deposit) where id=lid;
 else
  update estate_online.leases51 set paid=paid+taken,owed=outstanding,minutes=total where id=lid;
 end if;
end$$;
create function estate_online.tick51() returns void language plpgsql set search_path='' as $$
declare j estate_online.jobs51; lid bigint;
begin
 for j in select * from estate_online.jobs51 where (phase='offer' and offer_end<=now()) or (phase='active' and ends<=now()) loop
  if j.salary=0 then perform estate_online.cash51(j.boss,j.wage,'Возврат резерва смены №'||j.id);end if;
  update estate_online.jobs51 set phase='done' where id=j.id;
 end loop;
 update estate_online.leases51 set phase='open',tenant=null,offer_end=null where phase='offer' and offer_end<=now();
 for lid in select id from estate_online.leases51 where phase='active' and (started+minutes*interval '1 minute'<=now() or ends<=now() or owed>0) loop
  perform estate_online.settle51(lid,false);
 end loop;
end$$;
create function estate_online.action51(act text,d jsonb,uid bigint) returns void language plpgsql set search_path='' as $$
declare
 x bigint:=(d->>'id')::bigint; dest bigint:=(d->>'person')::bigint; n int:=(d->>'amount')::int;
 txt text:=btrim(d->>'text'); a estate_online.agencies51; j estate_online.jobs51; l estate_online.leases51; h estate_online.homes;
 k text:=d->>'kind'; b51 bigint; slots int;
begin
 select * into a from estate_online.agencies51 where boss=uid;
 select * into j from estate_online.jobs51 where id=x;
 select * into l from estate_online.leases51 where id=x;
 case act
 when 'agency51' then
  if coalesce(length(txt),0) not between 3 and 24 or coalesce(x,0) not between 1 and 7 or a.boss is not null then raise exception 'Проверь название и район офиса';end if;
  perform estate_online.cash51(uid,-3000000,'Покупка офиса');
  insert into estate_online.agencies51(boss,title,zones) values(uid,txt,array[x::int]);
 when 'branch51' then
  if a.boss is null or coalesce(x,0) not between 1 and 7 or x=any(a.zones) then raise exception 'Выбери новый район';end if;
  perform estate_online.cash51(uid,-1200000,'Открытие филиала');
  update estate_online.agencies51 set zones=array_append(zones,x::int),spend=spend+1200000 where boss=uid;
 when 'ads51' then
  if a.boss is null or a.promoted>now() then raise exception 'Проверь статус рекламы';end if;
  perform estate_online.cash51(uid,-30000,'Реклама агентства');
  update estate_online.agencies51 set promoted=now()+interval '1 day',spend=spend+30000 where boss=uid;
 when 'hire51' then
  if a.boss is null or coalesce(x,0) not in (1,2) or coalesce(n,0) not between 10000 and 500000 then raise exception 'Проверь условия вакансии';end if;
  select count(*) into slots from estate_online.jobs51 where boss=uid and phase<>'done';
  if slots>=2*cardinality(a.zones) then raise exception 'Нет свободных рабочих мест';end if;
  insert into estate_online.jobs51(boss,role51,wage) values(uid,x,n);
 when 'rentad51' then
  select * into h from estate_online.homes where id=x and owner=uid and not leased and price is null;
  if not found or coalesce(n,0) not between 1000 and 50000 or exists(select from estate_online.loans5 where asset=x and not closed) or exists(select from estate_online.auctions where home_id=x) then raise exception 'Нужен свободный объект без залога и торгов';end if;
  insert into estate_online.leases51(landlord,asset,rate51) values(uid,x,n);
 when 'request51','offer51' then
  if k='job' and j.phase='open' then b51:=j.boss;
  elsif k='lease' and l.phase='open' then b51:=l.landlord;
  else raise exception 'Объявление уже закрыто';end if;
  if act='request51' then
   if b51=uid or coalesce(length(txt),0) not between 2 and 120 then raise exception 'Добавь короткое сообщение';end if;
   insert into estate_online.requests51 values(k,x,uid,txt);
   perform estate_online.cash51(b51,0,case k when 'job' then 'Отклик на вакансию' else 'Новая заявка на аренду' end||' №'||x);
  else
   if b51<>uid or not exists(select from estate_online.requests51 where kind=k and ad=x and player=dest) then raise exception 'Отклик недоступен';end if;
   if k='job' then
    perform estate_online.cash51(uid,-j.wage,'Резерв оклада');
    update estate_online.jobs51 set worker=dest,phase='offer',offer_end=now()+interval '15 minutes' where id=x;
   else
    update estate_online.leases51 set tenant=dest,phase='offer',offer_end=now()+interval '15 minutes' where id=x;
   end if;
   perform estate_online.cash51(dest,0,case k when 'job' then 'Подпиши трудовой договор в разделе «Работа»' else 'Подпиши договор в разделе «Аренда»' end);
  end if;
 when 'signjob51' then
  if j.worker is distinct from uid or j.phase<>'offer' then raise exception 'Договор недоступен';end if;
  if exists(select from estate_online.jobs51 where worker=uid and phase='active') then raise exception 'Сначала закончи смену';end if;
  update estate_online.jobs51 set phase='active',ends=clock_timestamp()+interval '30 minutes' where id=x;
  perform estate_online.cash51(j.boss,0,'Сотрудник вышел на смену №'||x);
 when 'signlease51' then
  if l.tenant is distinct from uid or l.phase<>'offer' then raise exception 'Договор недоступен';end if;
  if exists(select from estate_online.leases51 where tenant=uid and phase='active') then raise exception 'Ты уже снимаешь жильё';end if;
  perform estate_online.cash51(uid,-4*l.rate51,'Первая минута и залог');
  perform estate_online.cash51(l.landlord,l.rate51,'Платёж жильца');
  update estate_online.leases51 set phase='active',started=now(),ends=now()+interval '30 minutes',deposit=3*rate51,minutes=1,paid=rate51 where id=x;
 when 'closejob51' then
  if j.id is null or j.phase='done' or (uid<>j.boss and uid is distinct from j.worker) or (j.phase='active' and (j.worker<>uid or j.progress<3)) then raise exception 'Нельзя закрыть эту смену';end if;
  if j.phase='offer' then perform estate_online.cash51(j.boss,j.wage,'Возврат резерва');end if;
  update estate_online.jobs51 set phase='done' where id=x;
 when 'closelease51' then
  if l.id is null or l.phase='done' or (uid<>l.landlord and uid is distinct from l.tenant) then raise exception 'Нет доступа к договору';end if;
  if l.phase='active' then
   if uid=l.landlord and l.owed=0 then raise exception 'Выселение возможно при задолженности';end if;
   perform estate_online.settle51(x,true);
  elsif l.tenant=uid then
   update estate_online.leases51 set phase='open',tenant=null where id=x;
   delete from estate_online.requests51 where kind='lease' and ad=x and player=uid;
  else update estate_online.leases51 set phase='done' where id=x;end if;
 when 'bonus51' then
  if j.boss is distinct from uid or j.phase not in ('active','done') or j.ends is null or coalesce(n,0) not between 1 and 1000000 then raise exception 'Проверь получателя и сумму';end if;
  if j.bonus is distinct from (d->>'previous')::bigint then raise exception 'Премия уже изменилась';end if;
  perform estate_online.cash51(uid,-n,'Премия сотруднику');
  perform estate_online.cash51(j.worker,n,'Премия директора');
  update estate_online.jobs51 set bonus=bonus+n where id=x;
  update estate_online.agencies51 set spend=spend+n where boss=uid;
 when 'advertise51' then
  if j.worker is distinct from uid or j.phase<>'active' or j.asset is null then raise exception 'Поручение недоступно';end if;
  select * into h from estate_online.homes where id=j.asset and owner=j.boss and price is not null;
  if not found or exists(select from estate_online.messages where sender=uid and recipient is null and listing=j.asset and sent>now()-interval '5 minutes') then raise exception 'Публикация доступна раз в 5 минут';end if;
  insert into estate_online.messages(sender,body,listing) values(uid,'Показ объекта №'||h.id||' · '||h.price||' ₽ · Владелец ID '||h.owner,h.id);
 when 'assign51' then
  if j.boss is distinct from uid or j.phase<>'active' or j.role51<>1 or j.asset is not null or not exists(select from estate_online.homes where owner=uid and price is not null and id=dest) then raise exception 'Выбери своё активное объявление';end if;
  update estate_online.jobs51 set asset=dest where id=x;
  perform estate_online.cash51(j.worker,0,'Директор поручил продажу объекта №'||dest);
 else raise exception 'Неизвестная команда';
 end case;
end$$;

create function estate_online.data51(uid bigint) returns jsonb language sql stable set search_path='' as $$
 select jsonb_build_object(
 'agencies',(select coalesce(jsonb_agg(q),'[]') from (
  select a.boss,a.title,a.zones,a.promoted,a.promoted>now() as ad,
  case when a.boss=uid then a.spend end as spend,case when a.boss=uid then a.sales end as sales
  from estate_online.agencies51 a order by a.promoted desc nulls last,a.boss)q),
 'jobs',(select coalesce(jsonb_agg(q),'[]') from (
  select j.* from estate_online.jobs51 j join estate_online.agencies51 a on a.boss=j.boss
   where j.phase='open' or j.boss=uid or j.worker=uid
   order by coalesce(a.promoted>now(),false) desc,j.id desc)q),
 'leases',(select coalesce(jsonb_agg(q),'[]') from (
  select l.*,h.kind from estate_online.leases51 l left join estate_online.homes h on h.id=l.asset
  where l.phase='open' or l.landlord=uid or l.tenant=uid order by l.id desc)q),
 'requests',(select coalesce(jsonb_agg(r),'[]') from estate_online.requests51 r where
  (r.kind='job' and exists(select from estate_online.jobs51 j where j.id=r.ad and j.phase='open' and (j.boss=uid or r.player=uid)))
  or (r.kind='lease' and exists(select from estate_online.leases51 l where l.id=r.ad and l.phase='open' and (l.landlord=uid or r.player=uid)))),
 'xp',(select coalesce(sum(progress*20+case when progress=3 then 20 else 0 end),0) from estate_online.jobs51 where worker=uid)
 )
$$;
revoke all on function estate_online.cash51(bigint,bigint,text),estate_online.guard51(),estate_online.broker51(),estate_online.work51(),estate_online.settle51(bigint,boolean),estate_online.tick51(),estate_online.action51(text,jsonb,bigint),estate_online.data51(bigint) from public,anon,authenticated;
create or replace function estate_online.gateway5(op text,args jsonb,api text) returns jsonb language plpgsql security definer set search_path='' as $$
declare
 me estate_online.players; access5 estate_online.panel5; cfg estate_online.config5; boss boolean; priv boolean;
 s jsonb; extra jsonb; pr estate_online.promo5; span5 interval; cnt int; mode5 text:=op;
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
 if left(op,3)='adm' then
  extra:=estate_online.admin5(substr(op,4),args,me,boss,coalesce(access5.rights,'{}'));
  mode5:='state';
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
 select * into strict me from estate_online.players where account=auth.uid();
 insert into estate_online.attendance5 values(date_trunc('minute',now()),(s->>'online')::int) on conflict(t) do update set n=greatest(estate_online.attendance5.n,excluded.n) where estate_online.attendance5.n<excluded.n;
 if priv then select count(*) into cnt from estate_online.flags where verdict is null;end if;
 return (s-'flags'-'creator'-'staff')||jsonb_build_object('city51',estate_online.data51(me.id),'staff',priv,'creator',boss,'rights',case when priv then access5.rights end,'pending',cnt,'admin',extra,
 'rates',jsonb_build_object('wage',cfg.wage,'active',me.wage5,'prices',cfg.prices,'taxes',cfg.taxes),
 'tech',case when cfg.starts is not null then jsonb_build_object('start',cfg.starts,'text',cfg.notice,'end',cfg.ends) end,
 'rating',coalesce((select rating from estate_online.panel5 where player=me.id),740),
 'penalties',coalesce((select jsonb_agg(q) from (select * from estate_online.penalty5 where player=me.id order by id desc limit 10)q),'[]'),
 'loans',coalesce((select jsonb_agg(q) from (select l.*,u.num,u.price,u.kind,least(l.term,greatest(1,floor(extract(epoch from (now()-l.started))/86400)::int,floor(l.paid::numeric*l.term/l.total)::int+1)) as step,
 greatest(0,floor(extract(epoch from (now()-l.started))/86400)::int-floor(l.paid::numeric*l.term/l.total)::int) as overdue from estate_online.loans5 l join estate_online.units5 u on u.id=l.unit where l.player=me.id order by l.id desc limit 12)q),'[]'),
 'forced',coalesce((select jsonb_agg(auction) from estate_online.loans5 where auction is not null and not closed),'[]'),
 'flatIds',coalesce((select jsonb_agg(u.asset) from estate_online.units5 u join estate_online.homes h on h.id=u.asset where h.owner=me.id or h.price is not null or exists(select from estate_online.auctions a where a.home_id=h.id)),'[]'),
 'sites',coalesce((select jsonb_agg(q) from (select z.id,z.title,z.zone,z.floors,z.style,z.yard,z.layout,z.developer,z.stage,z.ready,z.listed,z.delivered,
 case when z.developer=me.id then z.cost end as cost,case when z.developer=me.id then z.revenue end as revenue,
 (select count(*) from estate_online.units5 u where u.site=z.id and u.buyer is null) as available from estate_online.sites5 z where z.listed or z.developer=me.id order by z.id desc)q),'[]'),
 'units',coalesce((select jsonb_agg(q) from (select u.id,u.num,u.kind,u.price,u.site,u.asset,(u.buyer=me.id) as mine from estate_online.units5 u join estate_online.sites5 z on z.id=u.site where u.buyer=me.id or (u.buyer is null and z.listed) order by u.id)q),'[]'));
exception when unique_violation then raise exception 'Повторная операция или занятый код';
end$$;
