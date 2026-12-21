-- Only the gateway is callable. No client writes to private tables.
create table estate_online.panel5(
 player bigint primary key references estate_online.players on delete cascade,
 rights text[] not null default '{}', blocked boolean not null default false,
 reason text, rating int not null default 740
);
create table estate_online.audit5(
 id bigint generated always as identity primary key, at timestamptz not null default clock_timestamp(),
 actor bigint not null, action text not null, target bigint, detail jsonb not null
);
create unique index gift_request5 on estate_online.audit5(actor,(detail->>'ticket')) where action='gift';
create table estate_online.config5(
 id int primary key check(id=1), wage int default 50000, prices int[] default '{1200000,2200000,3900000}',
 taxes int[] default '{2000,6000,4500}', starts timestamptz, ends timestamptz, pause boolean default false, notice text
);
insert into estate_online.config5(id) values(1);
create table estate_online.promo5(code text primary key, amount int not null, stock int not null, until timestamptz not null);
create table estate_online.used5(code text, player bigint, primary key(code,player));
create table estate_online.penalty5(
 id bigint generated always as identity primary key,player bigint not null, message bigint, why text not null,
 duration int not null, at timestamptz not null default clock_timestamp(), appeal text, reply text, revoked boolean default false
);
create table estate_online.titles5(
 id bigint generated always as identity primary key, asset bigint not null, buyer bigint not null, seller bigint,
 kind integer not null, cost bigint, at timestamptz not null default clock_timestamp(),restored boolean default false
);
create index title_asset5 on estate_online.titles5(asset,id desc);
create index title_buyer5 on estate_online.titles5(buyer,id desc);
create table estate_online.attendance5(t timestamptz primary key, n int not null);
create table estate_online.alert5(id bigint generated always as identity primary key, player bigint, amount bigint, at timestamptz default clock_timestamp(),review text);
alter table estate_online.players add column joined5 timestamptz,add column wage5 int default 50000;
alter table estate_online.players alter column joined5 set default clock_timestamp();
create table estate_online.sites5(
 id bigint generated always as identity primary key, developer bigint references estate_online.players,
 title text, zone int not null, floors int not null, style int, yard int, layout int, cost bigint not null, revenue bigint default 0,
 stage int not null default 0, ready timestamptz, listed boolean default false, delivered boolean default false
);
insert into estate_online.sites5(title,zone,floors,cost,stage,listed,delivered,style,yard,layout)
 values('ЖК «Речной»',1,8,0,4,true,true,1,1,1);
create table estate_online.units5(id bigint generated always as identity primary key,site bigint references estate_online.sites5, num int,kind int,price int,buyer bigint,asset bigint,unique(site,num));
insert into estate_online.units5(site,num,kind,price)
 select 1,n,1+(n-1)%3,(array[1800000,2400000,3200000])[1+(n-1)%3] from generate_series(1,48)n;
create table estate_online.loans5(
 id bigint generated always as identity primary key, player bigint not null references estate_online.players on delete cascade,
 unit bigint unique references estate_online.units5, asset bigint, plan int not null,
 started timestamptz not null default clock_timestamp(), total int not null, term int not null, paid int default 0,
 fine int default 0, warned int default 0, late int default 0, auction bigint, closed boolean default false,summary text);
create unique index single_loan5 on estate_online.loans5(player) where not closed;
create index loan_asset5 on estate_online.loans5(asset) where not closed;
create function estate_online.title5() returns trigger language plpgsql set search_path='' as $$
begin
 if tg_op='INSERT' or new.owner<>old.owner then
  insert into estate_online.titles5(asset,buyer,seller,kind,cost) values(new.id,new.owner,old.owner,new.kind,new.bought);
 end if;
 return new;
end$$;
create trigger title5 after insert or update of owner on estate_online.homes for each row execute function estate_online.title5();
create function estate_online.detector5() returns trigger language plpgsql set search_path='' as $$
begin
 if new.channel='bank' and new.delta>0 and exists(select from estate_online.mail m where m.owner=new.owner and m.channel='bank' and m.delta=new.delta and m.at>=new.at-interval '4 seconds') then
 insert into estate_online.alert5(player,amount) values(new.owner,new.delta);
 end if;
 return new;
end$$;
create trigger detect5 before insert on estate_online.mail for each row execute function estate_online.detector5();
create function estate_online.secure5() returns trigger language plpgsql set search_path='' as $$
begin
 if exists(select from estate_online.loans5 where asset=new.id and not closed) and (new.price is not null or new.owner<>old.owner) then raise exception 'Сначала погаси долг за квартиру';end if;
 return new;
end$$;
create trigger collateral5 before update of price,owner on estate_online.homes for each row execute function estate_online.secure5();
create function estate_online.sale5(lot estate_online.auctions) returns bigint language plpgsql set search_path='' as $$
declare l estate_online.loans5; proceeds bigint; memo text;
begin
 select * into l from estate_online.loans5 where auction=lot.id and not closed;
 if not found then return lot.price;end if;
 proceeds:=lot.price-(l.total-l.paid)-l.fine;
 if proceeds<0 then raise exception 'Ставка не покрывает долг';end if;
 memo:='Продажа за '||lot.price||' ₽ · долг '||(l.total-l.paid)||' ₽ · штраф '||l.fine||' ₽ · возвращено '||proceeds||' ₽';
 update estate_online.loans5 set closed=true,summary=memo where id=l.id;
 insert into estate_online.mail(owner,channel,body) values(l.player,'gov',memo);
 return proceeds;
end$$;

-- Update only the pricing and settlement expressions of the existing rules.
do $patch$
declare src text; v text; a text; b text; item text[];
begin
 foreach item slice 1 in array array[
 ['play','cost:=(array[1200000,2200000,3900000])[k];','select prices[k] into cost from estate_online.config5;'],
 ['play','set deadline=t+interval ''15 seconds''','set wage5=(select wage from estate_online.config5),deadline=t+interval ''15 seconds'''],
 ['play','cash=cash+50000,jobs','cash=cash+p.wage5,jobs'],
 ['phone','amt:=(array[2000,6000,4500])[h.kind];','select taxes[h.kind] into amt from estate_online.config5;'],
 ['track','price:=(array[1200000,2200000,3900000])[new.kind];','select prices[new.kind] into price from estate_online.config5;'],
 ['social','if lot.bidder is not null then','if lot.bidder is not null then
     amount:=estate_online.sale5(lot);
     perform set_config(''estate.sale'',lot.price::text,true);'],
 ['social','cash=cash+lot.price where id=lot.seller;','cash=cash+amount where id=lot.seller;
     perform set_config(''estate.sale'','''',true);
   elsif exists(select from estate_online.loans5 where auction=lot.id and not closed) then
     insert into estate_online.auctions(home_id,seller,price,ends_at) values(lot.home_id,lot.seller,lot.price,stamp+interval ''180 seconds'') returning id into target;
     update estate_online.loans5 set auction=target where auction=lot.id;'],
 ['social','if not exists(select from estate_online.homes where id=target and owner=me.id and price is null)','if exists(select from estate_online.loans5 where asset=target and not closed) or not exists(select from estate_online.homes where id=target and owner=me.id and price is null)']
 ] loop
  select pg_get_functiondef(p.oid) into strict src from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='estate_online' and p.proname=item[1];
  a:=item[2];b:=item[3];v:=replace(src,a,b);
  if src=v then raise exception 'Version mismatch %',item[1];end if;
  execute v;
 end loop;
end $patch$;

create function estate_online.deliver5(u estate_online.units5) returns void language plpgsql set search_path='' as $$
declare h bigint;
begin
 if u.asset is not null or u.buyer is null then return;end if;
 insert into estate_online.homes(owner,kind,paid) values(u.buyer,u.kind,clock_timestamp()) returning id into h;
 update estate_online.homes set bought=u.price where id=h;
 update estate_online.titles5 set cost=u.price where asset=h;
 update estate_online.units5 set asset=h where id=u.id;
 update estate_online.loans5 set asset=h where unit=u.id;
 insert into estate_online.mail(owner,channel,body) values(u.buyer,'gov','Ключи выданы · квартира №'||u.num||' · объект №'||h);
end$$;
create function estate_online.tick5() returns void language plpgsql set search_path='' as $$
declare l estate_online.loans5; days int; f int; lvl int; aid bigint; u estate_online.units5; s estate_online.sites5;
begin
 for s in select * from estate_online.sites5 where not delivered and ready<=now() loop
  update estate_online.sites5 set stage=4,delivered=true where id=s.id;
  for u in select * from estate_online.units5 where site=s.id and buyer is not null and asset is null loop
   perform estate_online.deliver5(u);
  end loop;
  insert into estate_online.mail(owner,channel,body) values(s.developer,'gov',s.title||' · Дом сдан');
 end loop;
 for l in select * from estate_online.loans5 where not closed and auction is null and started<=now()-interval '1 day' loop
  days:=greatest(0,floor(extract(epoch from (now()-l.started))/86400)::int-floor(l.paid::numeric*l.term/l.total)::int);
  lvl:=case when days>=10 then 10 when days>=9 then 9 when days>=7 then 7 when days>0 then 1 else 0 end;
  if lvl<=l.warned then continue;end if;
  f:=coalesce(nullif(l.fine,0),ceil(l.total::numeric/l.term/100)::int);
  if l.warned=0 then
    update estate_online.panel5 set rating=greatest(0,rating-20) where player=l.player;
  end if;
  aid:=null;
  if lvl=10 then
   insert into estate_online.auctions(home_id,seller,price,ends_at) values(l.asset,l.player,greatest(100000,l.total-l.paid+f,(select price from estate_online.units5 where id=l.unit)),clock_timestamp()+interval '180 seconds') returning id into aid;
  end if;
  update estate_online.loans5 set warned=lvl,fine=f,late=late+case when warned=0 then 1 else 0 end,auction=aid where id=l.id;
  insert into estate_online.mail(owner,channel,body) values(l.player,case when lvl>=9 then 'gov' else 'bank' end,case lvl when 10 then 'Квартира выставлена на торги' when 9 then 'Арест квартиры. Погаси долг до торгов' when 7 then 'Предупреждение банка. На 10-й день просрочки начнутся торги' else 'Платёж просрочен. Разовый штраф '||f||' ₽' end);
 end loop;
end$$;
create function estate_online.build5(act text,j jsonb,me estate_online.players) returns void language plpgsql set search_path='' as $$
declare
 s estate_online.sites5; u estate_online.units5; l estate_online.loans5;
 dest bigint:=(j->>'id')::bigint; k int:=(j->>'plan')::int;
 floors5 int:=(j->>'floors')::int; style5 int:=(j->>'style')::int; yard5 int:=(j->>'yard')::int; layout5 int:=(j->>'layout')::int;
 amt int; day5 int; debt int; down5 int; term5 int; n int; t text:=btrim(j->>'title');
begin
 case act
 when 'land' then
  if coalesce(dest,0) not between 1 and 7 or coalesce(length(t),0) not between 3 and 28 then raise exception 'Выбери участок и название';end if;
  if exists(select from estate_online.sites5 where developer=me.id and not delivered) then raise exception 'Сначала закончи предыдущий проект';end if;
  update estate_online.players set cash=cash-8000000 where id=me.id and cash>=8000000;
  if not found then raise exception 'Нужно 8 000 000 ₽ на землю';end if;
  insert into estate_online.sites5(developer,title,zone,floors,cost) values(me.id,t,dest,0,8000000);
 when 'design' then
  if coalesce(floors5,0) not between 3 and 8 or coalesce(style5,0) not between 1 and 3 or coalesce(yard5,0) not between 1 and 3 or coalesce(layout5,0) not between 1 and 3 then raise exception 'Проверь параметры ЖК';end if;
  amt:=floors5*8000000+style5*1000000+yard5*2000000;
  update estate_online.sites5 set floors=floors5,style=style5,yard=yard5,layout=layout5,cost=cost+amt,stage=1,ready=clock_timestamp()+interval '30 minutes' where id=dest and developer=me.id and stage=0;
  if not found then raise exception 'Проект уже утверждён';end if;
  update estate_online.players set cash=cash-amt where id=me.id and cash>=amt;
  if not found then raise exception 'Недостаточно денег на строительство';end if;
  insert into estate_online.units5(site,num,kind,price)
   select dest,i,q,(array[1800000,2400000,3200000])[q]+(style5+yard5-2)*50000 from
   (select i,(case layout5 when 1 then array[1,2,3] when 2 then array[1,1,2] else array[2,3,3] end)[1+(i-1)%3] q from generate_series(1,6*floors5)i) v;
 when 'publish' then
  update estate_online.sites5 set listed=true where id=dest and developer=me.id and stage>0 and not listed;
  if not found then raise exception 'Продажи недоступны';end if;
 when 'unit' then
  select * into u from estate_online.units5 where id=dest and buyer is null;
  if not found or u.price is distinct from (j->>'price')::int or coalesce(k,-1) not between 0 and 3 then raise exception 'Проверь предложение';end if;
  select * into s from estate_online.sites5 where id=u.site and listed;
  if not found or s.developer=me.id then raise exception 'Недоступный объект';end if;
  if s.developer is not null and k<>0 then raise exception 'У частного застройщика доступна полная оплата';end if;
  down5:=case k when 1 then u.price/5 when 2 then u.price/3 when 3 then 0 else u.price end;
  debt:=case k when 1 then u.price*9/10 when 2 then u.price-down5 when 3 then u.price*12/10 else 0 end;
  term5:=(array[30,10,20])[k];
  if k>0 then
   insert into estate_online.panel5(player) values(me.id) on conflict do nothing;
   if exists(select from estate_online.loans5 where player=me.id and not closed) or (k=3 and (me.jobs<10 or (select rating from estate_online.panel5 where player=me.id)<600)) then raise exception 'Нужны закрытые долги. Для кредита нужно 10 показов и рейтинг от 600';end if;
   insert into estate_online.loans5(player,unit,plan,total,term) values(me.id,u.id,k,debt,term5);
  end if;
  update estate_online.players set cash=cash-down5 where id=me.id and cash>=down5;
  if not found then raise exception 'Недостаточно денег на счёте';end if;
  update estate_online.units5 set buyer=me.id where id=u.id returning * into u;
  update estate_online.sites5 set revenue=revenue+u.price where id=s.id;
  update estate_online.players set cash=cash+u.price where id=s.developer;
  if s.delivered then perform estate_online.deliver5(u);end if;
  if s.developer is null then
   insert into estate_online.units5(site,num,kind,price) select 1,max(num)+1,u.kind,u.price from estate_online.units5 where site=1;
  end if;
 when 'repay' then
  select * into l from estate_online.loans5 where player=me.id and id=dest and not closed and auction is null;
  if not found then raise exception 'Платёж недоступен';end if;
  day5:=greatest(1,floor(extract(epoch from (now()-l.started))/86400)::int);
  n:=least(l.term,greatest(day5,floor(l.paid::numeric*l.term/l.total)::int+1));
  amt:=case when k=1 then l.total else ceil(l.total::numeric*n/l.term)::int end-l.paid;
  if amt+l.fine is distinct from (j->>'amount')::int then raise exception 'График обновился. Проверь сумму';end if;
  update estate_online.players set cash=cash-amt-l.fine where id=me.id and cash>=amt+l.fine;
  if not found then raise exception 'Недостаточно денег на счёте';end if;
  update estate_online.loans5 set paid=paid+amt,closed=paid+amt=total,fine=0,warned=0,summary=case when paid+amt=total then 'Погашено полностью' end where id=l.id;
  update estate_online.panel5 set rating=least(1000,rating+case when l.fine=0 then 2 else 0 end) where player=me.id;
  insert into estate_online.mail(owner,channel,body) values(me.id,'bank','Платёж по договору №'||l.id||' · '||(amt+l.fine)||' ₽');
 end case;
end$$;

create function estate_online.admin5(act text,j jsonb,me estate_online.players,boss boolean,rights5 text[]) returns jsonb language plpgsql set search_path='' as $$
declare
 dest bigint:=(j->>'id')::bigint; target estate_online.players; msg estate_online.messages;
 n int:=(j->>'amount')::int; hours5 int:=coalesce((j->>'hours')::int,0);
 txt text:=btrim(j->>'body'); code5 text:=upper(btrim(j->>'code')); perms text[]; rec estate_online.penalty5;
 count5 int:=(j->>'count')::int; days5 int:=(j->>'days')::int; tg estate_online.titles5; period5 interval; since5 timestamptz;
begin
 if not boss and not ('review'=any(rights5)) then raise exception 'Нет доступа';end if;
 if not boss and act not in ('panel','judge','reply','block','lookup') then raise exception 'Только для Создателя';end if;
 select * into target from estate_online.players where id=dest;
 if act in ('rights','lookup','block','gift') and target.id is null then raise exception 'Игрок не найден';end if;
 if act in ('rights','block') and (me.id=dest or exists(select from estate_online.controls where player=dest and creator)) then raise exception 'Защищённый профиль';end if;
 if act in ('judge','reply','block','gift','announce','maintenance') and coalesce(length(txt),0) not between 3 and 240 then raise exception 'Нужен текст от 3 до 240 знаков';end if;
 case act
 when 'panel' then null;
 when 'rights' then
  select coalesce(array_agg(distinct v),'{}') into perms from jsonb_array_elements_text(j->'permissions') v where v in ('review','hide','mute','block');
  if cardinality(perms)>0 and not ('review'=any(perms)) then raise exception 'Сначала разреши просмотр жалоб';end if;
  insert into estate_online.panel5(player,rights) values(dest,perms) on conflict(player) do update set rights=excluded.rights;
  update estate_online.controls set staff=false where player=dest and not creator;
 when 'block' then
  if not boss and (not ('block'=any(rights5)) or exists(select from estate_online.panel5 where player=dest and cardinality(rights)>0)) then raise exception 'Недостаточно прав';end if;
  insert into estate_online.panel5(player,blocked,reason) values(dest,(j->>'on')::boolean,txt) on conflict(player) do update set blocked=excluded.blocked,reason=excluded.reason;
 when 'lookup' then
  return jsonb_build_object('id',dest,'nick',target.nick,'avatar',target.avatar,'cash',case when boss then target.cash end,
   'blocked',coalesce((select blocked from estate_online.panel5 where player=dest),false),
   'rights',case when boss then coalesce((select to_jsonb(rights) from estate_online.panel5 where player=dest),'[]') end,
   'history',coalesce((select jsonb_agg(q) from (select why,duration,at,revoked from estate_online.penalty5 where player=dest order by id desc limit 20)q),'[]'),
   'homes',case when boss then (select count(*) from estate_online.homes where owner=dest) end,
   'deals',case when boss then coalesce((select jsonb_agg(q) from (select t.*,h.owner from estate_online.titles5 t left join estate_online.homes h on h.id=t.asset where t.buyer=dest or t.seller=dest order by t.id desc limit 40)q),'[]') end);
 when 'restore' then
  select * into tg from estate_online.titles5 where id=dest and not restored and cost>0;
  if not found or exists(select from estate_online.homes where id=tg.asset) or exists(select from estate_online.titles5 where asset=tg.asset and id>tg.id) then raise exception 'Нет подтверждённого основания для восстановления';end if;
  insert into estate_online.homes(id,owner,kind,paid) overriding system value values(tg.asset,tg.buyer,tg.kind,now());
  update estate_online.homes set bought=tg.cost where id=tg.asset;
  update estate_online.titles5 set restored=true where id=tg.id;
  update estate_online.titles5 set cost=tg.cost,restored=true where asset=tg.asset and id>tg.id;
 when 'judge' then
  select * into msg from estate_online.messages where id=dest and recipient is null and sender<>me.id;
  if not found or (not boss and exists(select from estate_online.controls where player=msg.sender and creator)) then raise exception 'Решение недоступно';end if;
  if hours5 not in (0,1,6,24) or (not boss and ((hours5>0 and not ('mute'=any(rights5))) or (j->>'hide'='true' and not ('hide'=any(rights5))))) then raise exception 'Недостаточно прав';end if;
  update estate_online.flags set verdict=case when hours5>0 then 'mute' when j->>'hide'='true' then 'hide' else 'dismiss' end,reviewer=me.id,reviewed_at=now() where message=dest and verdict is null;
  if not found then raise exception 'Жалоба уже закрыта';end if;
  if j->>'hide'='true' then update estate_online.messages set body='[Сообщение скрыто]',listing=null where id=dest;end if;
  if hours5>0 then
    insert into estate_online.controls(player,muted_until) values(msg.sender,now()+make_interval(hours=>hours5))
     on conflict(player) do update set muted_until=greatest(estate_online.controls.muted_until,excluded.muted_until);
  end if;
  if hours5>0 or j->>'hide'='true' then
   insert into estate_online.penalty5(player,message,why,duration) values(msg.sender,dest,txt,hours5);
   insert into estate_online.mail(owner,channel,body) values(msg.sender,'gov','Модерация общего чата · '||txt||' · Обжалование в настройках');
  end if;
 when 'reply' then
  select * into rec from estate_online.penalty5 where id=dest and appeal is not null and reply is null and player<>me.id;
  if not found or (not boss and j->>'revoke'='true') then raise exception 'Решение недоступно';end if;
  update estate_online.penalty5 set reply=txt,revoked=coalesce((j->>'revoke')::boolean,false) where id=dest;
  if j->>'revoke'='true' then
   update estate_online.controls set muted_until=(select max(at+make_interval(hours=>duration)) from estate_online.penalty5 where player=rec.player and not revoked and duration>0) where player=rec.player;
  end if;
  insert into estate_online.mail(owner,channel,body) values(rec.player,'gov','Ответ администрации · '||txt);
 when 'announce' then
  insert into estate_online.mail(owner,channel,body) select id,'gov','Объявление · '||txt from estate_online.players;
 when 'gift' then
  if coalesce(n,0) not between 1 and 10000000 or nullif(j->>'ticket','') is null then raise exception 'Проверь сумму и номер выдачи';end if;
  update estate_online.players set cash=cash+n where id=dest;
  insert into estate_online.mail(owner,channel,body) values(dest,'gov','Подарок · '||n||' ₽ · '||txt);
 when 'promo' then
  if coalesce(code5,'') !~ '^[A-Z0-9_]{3,18}$' or coalesce(n,0) not between 1 and 10000000 or coalesce(count5,0) not between 1 and 10000 or coalesce(days5,0) not between 1 and 365 then raise exception 'Проверь параметры кода';end if;
  insert into estate_online.promo5 values(code5,n,count5,now()+make_interval(days=>days5));
 when 'price' then
  if dest=0 and n between 1000 and 500000 then update estate_online.config5 set wage=n;
  elsif dest between 1 and 3 and n between 100000 and 20000000 then update estate_online.config5 set prices[dest]=n;
  elsif dest between 4 and 6 and n between 0 and 100000 then update estate_online.config5 set taxes[dest-3]=n;
  else raise exception 'Цена вне диапазона';end if;
 when 'maintenance' then
  if (j->>'start')::timestamptz between now()+interval '1 minute' and now()+interval '30 days' and n between 1 and 240 then
   update estate_online.config5 set starts=(j->>'start')::timestamptz,ends=(j->>'start')::timestamptz+make_interval(mins=>n),pause=coalesce((j->>'pause')::boolean,false),notice=txt;
   insert into estate_online.mail(owner,channel,body) select id,'gov','Техработы · '||to_char((j->>'start')::timestamptz at time zone 'Europe/Moscow','DD.MM HH24:MI')||' МСК · '||txt from estate_online.players;
  else raise exception 'Укажи будущую дату и от 1 до 240 минут';end if;
 when 'canceltech' then update estate_online.config5 set starts=null,ends=null,pause=false,notice=null;
 when 'checked' then update estate_online.alert5 set review=case when j->>'falseAlarm'='true' then 'Ложная тревога' else 'Проверено' end where id=dest and review is null;
 when 'statistics' then
  period5:=case days5 when 30 then interval '30 days' when 7 then interval '7 days' else interval '1 day' end;
  since5:=now()-period5;
  return jsonb_build_object('peak',(select max(z.n) from estate_online.attendance5 z where t>=date_trunc('minute',since5)),
  'series',(select jsonb_agg(q) from (select floor(extract(epoch from (t-since5))*12/extract(epoch from period5)) as x,max(z.n) as y from estate_online.attendance5 z where t>=since5 group by 1 order by 1)q),
  'new',(select count(*) from estate_online.players where joined5>=since5),
  'deals',(select count(*) from estate_online.titles5 where at>=since5 and not restored),
  'volume',(select coalesce(sum(cost),0) from estate_online.titles5 where at>=since5 and not restored),
  'income',(select coalesce(sum(delta),0) from estate_online.mail where channel='bank' and delta>0 and at>=since5));
 else raise exception 'Неизвестный раздел';
 end case;
 if act<>'panel' then
  insert into estate_online.audit5(actor,action,target,detail) values(me.id,act,dest,j-'ticketPrivate');
 end if;
 return jsonb_build_object('queue',coalesce((select jsonb_agg(q) from
 (select f.id,f.message,f.reason,f.original,m.sender,(select count(*) from estate_online.penalty5 where player=m.sender and not revoked) as strikes,
 (select jsonb_agg(w) from (select z.sender,z.body from estate_online.messages z where z.recipient is null and z.id<m.id order by z.id desc limit 2)w) as context
 from estate_online.flags f join estate_online.messages m on m.id=f.message where f.verdict is null and m.recipient is null and m.sender<>me.id order by f.id limit 50)q),'[]'),
 'appeals',coalesce((select jsonb_agg(q) from (select * from estate_online.penalty5 where appeal is not null and reply is null order by id limit 50)q),'[]'),
 'team',case when boss then coalesce((select jsonb_agg(q) from (select player,rights from estate_online.panel5 where cardinality(rights)>0)q),'[]') end,
 'audit',case when boss then coalesce((select jsonb_agg(q) from (select * from estate_online.audit5 order by id desc limit 60)q),'[]') end,
 'alerts',case when boss then coalesce((select jsonb_agg(q) from (select * from estate_online.alert5 where review is null order by id desc limit 50)q),'[]') end,
 'codes',case when boss then coalesce((select jsonb_agg(q) from (select * from estate_online.promo5 order by until desc limit 30)q),'[]') end);
end$$;

create function estate_online.gateway5(op text,args jsonb,api text) returns jsonb language plpgsql security definer set search_path='' as $$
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
  end if;
  update estate_online.config5 set starts=null,ends=null,pause=false,notice=null returning * into cfg;
 end if;
 if left(op,3)='adm' and (not priv or api<>'world') then raise exception 'Нет доступа';end if;
 if op='resolve' and not boss then raise exception 'Нет доступа';end if;
 perform estate_online.tick5();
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
 return (s-'flags'-'creator'-'staff')||jsonb_build_object('staff',priv,'creator',boss,'rights',case when priv then access5.rights end,'pending',cnt,'admin',extra,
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
alter table estate_online.panel5 enable row level security;
revoke all on estate_online.panel5 from public,anon,authenticated;
alter table estate_online.audit5 enable row level security;
revoke all on estate_online.audit5 from public,anon,authenticated;
alter table estate_online.config5 enable row level security;
revoke all on estate_online.config5 from public,anon,authenticated;
alter table estate_online.promo5 enable row level security;
revoke all on estate_online.promo5 from public,anon,authenticated;
alter table estate_online.used5 enable row level security;
revoke all on estate_online.used5 from public,anon,authenticated;
alter table estate_online.penalty5 enable row level security;
revoke all on estate_online.penalty5 from public,anon,authenticated;
alter table estate_online.titles5 enable row level security;
revoke all on estate_online.titles5 from public,anon,authenticated;
alter table estate_online.attendance5 enable row level security;
revoke all on estate_online.attendance5 from public,anon,authenticated;
alter table estate_online.alert5 enable row level security;
revoke all on estate_online.alert5 from public,anon,authenticated;
alter table estate_online.sites5 enable row level security;
revoke all on estate_online.sites5 from public,anon,authenticated;
alter table estate_online.units5 enable row level security;
revoke all on estate_online.units5 from public,anon,authenticated;
alter table estate_online.loans5 enable row level security;
revoke all on estate_online.loans5 from public,anon,authenticated;
revoke all on function estate_online.title5() from public,anon,authenticated;
revoke all on function estate_online.detector5() from public,anon,authenticated;
revoke all on function estate_online.secure5() from public,anon,authenticated;
revoke all on function estate_online.sale5(estate_online.auctions) from public,anon,authenticated;
revoke all on function estate_online.deliver5(estate_online.units5) from public,anon,authenticated;
revoke all on function estate_online.tick5() from public,anon,authenticated;
revoke all on function estate_online.build5(text,jsonb,estate_online.players) from public,anon,authenticated;
revoke all on function estate_online.admin5(text,jsonb,estate_online.players,boolean,text[]) from public,anon,authenticated;
revoke all on function estate_online.gateway5(text,jsonb,text) from public,anon,authenticated;
grant execute on function estate_online.gateway5(text,jsonb,text) to authenticated;
revoke all on function estate_online.play(text,jsonb) from public,anon,authenticated;
create or replace function public.estate_play(op text,args jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select estate_online.gateway5(op,args,'play')$$;
revoke all on function public.estate_play(text,jsonb) from public,anon;
grant execute on function public.estate_play(text,jsonb) to authenticated;
revoke all on function estate_online.social(text,jsonb) from public,anon,authenticated;
create or replace function public.estate_social(op text,args jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select estate_online.gateway5(op,args,'social')$$;
revoke all on function public.estate_social(text,jsonb) from public,anon;
grant execute on function public.estate_social(text,jsonb) to authenticated;
revoke all on function estate_online.battle(text,jsonb) from public,anon,authenticated;
create or replace function public.estate_battle(op text,args jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select estate_online.gateway5(op,args,'battle')$$;
revoke all on function public.estate_battle(text,jsonb) from public,anon;
grant execute on function public.estate_battle(text,jsonb) to authenticated;
revoke all on function estate_online.phone(text,jsonb) from public,anon,authenticated;
create or replace function public.estate_phone(op text,args jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select estate_online.gateway5(op,args,'phone')$$;
revoke all on function public.estate_phone(text,jsonb) from public,anon;
grant execute on function public.estate_phone(text,jsonb) to authenticated;
revoke all on function estate_online.hub(text,jsonb) from public,anon,authenticated;
create or replace function public.estate_hub(op text,args jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select estate_online.gateway5(op,args,'hub')$$;
revoke all on function public.estate_hub(text,jsonb) from public,anon;
grant execute on function public.estate_hub(text,jsonb) to authenticated;
revoke all on function estate_online.career(text,jsonb) from public,anon,authenticated;
create or replace function public.estate_career(op text,args jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select estate_online.gateway5(op,args,'career')$$;
revoke all on function public.estate_career(text,jsonb) from public,anon;
grant execute on function public.estate_career(text,jsonb) to authenticated;
create or replace function public.estate_world(op text,args jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select estate_online.gateway5(op,args,'world')$$;
revoke all on function public.estate_world(text,jsonb) from public,anon;
grant execute on function public.estate_world(text,jsonb) to authenticated;
