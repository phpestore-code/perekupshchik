alter table estate_online.players add column wallet bigint not null default 0 check(wallet>=0),add column savings bigint not null default 0 check(savings>=0);
alter table estate_online.homes add column bought bigint, add column repairs integer not null default 0, add column taxday date,add column leased boolean not null default true;
create table estate_online.rooms(id bigint generated always as identity primary key,title text not null,members bigint[] not null);
create table estate_online.mail(id bigint generated always as identity primary key,owner bigint,channel text not null,sender bigint,body text not null,delta bigint,at timestamptz not null default clock_timestamp());
create index mail_read on estate_online.mail(owner,channel,id desc);
create table estate_online.terms(id bigint generated always as identity primary key,home bigint not null,seller bigint not null,buyer bigint not null,amount bigint not null,actor bigint not null,phase text not null);
create index terms_home on estate_online.terms(home);
alter table estate_online.rooms enable row level security;
alter table estate_online.mail enable row level security;
alter table estate_online.terms enable row level security;
revoke all on estate_online.rooms,estate_online.mail,estate_online.terms from public,anon,authenticated;

create function estate_online.track() returns trigger language plpgsql set search_path='' as $$
declare reason text:=current_setting('estate.action',true); price bigint;
begin
 if tg_table_name='homes' then
   if tg_op='UPDATE' then
     update estate_online.terms set phase='closed' where home=new.id and phase in ('open','agreed');
     if old.owner=new.owner then return new; end if;
     price:=coalesce(nullif(current_setting('estate.sale',true),'')::bigint,old.price);
     insert into estate_online.mail(owner,channel,body) values(old.owner,'gov','Переданы ключи от объекта №'||new.id);
     new.repairs:=0;new.leased:=true;
   else price:=(array[1200000,2200000,3900000])[new.kind];end if;
   new.bought:=price;
   insert into estate_online.mail(owner,channel,body) values(new.owner,'gov','Право зарегистрировано · объект №'||new.id);
 elsif tg_table_name='auctions' then
   if tg_op='DELETE' then
     if old.bidder is not null then
       insert into estate_online.mail(owner,channel,body) values(old.bidder,'lots','Выигран лот №'||old.id),(old.seller,'lots','Продан лот №'||old.id);
     end if;
     return old;
   elsif old.bidder is not null then
     insert into estate_online.mail(owner,channel,body) values(old.bidder,'lots','Ставку перебили · лот №'||old.id);
   end if;
 elsif new.cash<>old.cash then
   insert into estate_online.mail(owner,channel,delta,body) values(new.id,'bank',new.cash-old.cash,
   case reason when 'pay' then 'Перевод' when 'save' then 'Копилка' when 'wallet' then 'Наличные'
   when 'finish' then 'Показ квартиры' when 'rent' then 'Аренда' when 'repair' then 'Ремонт'
   when 'tax' then 'Налог' when 'buy' then 'Покупка жилья' when 'build' then 'Стройка' when 'claim' then 'Награда'
   when 'bid' then 'Торги' when 'deal' then 'Сделка в Телеге' when 'trade' then 'Сделка на рынке' else 'Изменение баланса' end);
   if new.jobs>old.jobs then insert into estate_online.mail(owner,channel,body) values(new.id,'jobs','Показ оплачен. Доступен следующий заказ.');end if;
 end if;
 return new;
end $$;
revoke all on function estate_online.track() from public,anon,authenticated;
create trigger track_balance after update of cash on estate_online.players for each row execute function estate_online.track();
create trigger track_title before insert or update of owner,price on estate_online.homes for each row execute function estate_online.track();
create trigger track_auction after delete or update of bidder on estate_online.auctions for each row execute function estate_online.track();

create function estate_online.phone(op text,args jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare
 me estate_online.players; h estate_online.homes; d estate_online.terms;
 target bigint:=(args->>'id')::bigint; amt bigint:=(args->>'amount')::bigint;
 txt text:=btrim(args->>'body'); chan text:=args->>'channel'; ids bigint[];
 result jsonb; today date:=(now() at time zone 'UTC')::date;
begin
 perform pg_advisory_xact_lock(4800048);
 perform set_config('estate.action',op,true);
 if op in ('lease','room','say','quote','counter','agree','reject','deal','wallet','save','pay','repair','tax') then
  result:=estate_online.battle('state','{}');
  select * into strict me from estate_online.players where account=auth.uid();
  case op
  when 'room' then
    select array_agg(distinct v::bigint) into ids from jsonb_array_elements_text(args->'ids') v;
    if coalesce(cardinality(ids),0) not between 1 and 20 or coalesce(length(txt),0) not between 2 and 32 or
     exists(select from unnest(ids) k where not exists(select from estate_online.friendships f where f.accepted and ((f.sender=me.id and f.recipient=k) or(f.recipient=me.id and f.sender=k)))) then raise exception 'Выбери друзей и название группы';end if;
    insert into estate_online.rooms(title,members) values(txt,array_append(ids,me.id)) returning id into target;
  when 'say' then
    if not(coalesce(chan='c'||me.company,false) or exists(select from estate_online.rooms r where chan='g'||r.id and me.id=any(r.members))) then raise exception 'Нет доступа к группе';end if;
    if coalesce(length(txt),0) not between 1 and 300 or exists(select from estate_online.mail where sender=me.id and at>clock_timestamp()-interval '1 second') then raise exception 'Проверь текст и подожди секунду';end if;
    insert into estate_online.mail(channel,sender,body) values(chan,me.id,txt);
  when 'wallet','save','pay' then
    if amt is null or amt=0 or amt not between -1000000000 and 1000000000 or amt>me.cash then raise exception 'Проверь сумму и баланс';end if;
    if op='pay' then
      if amt<0 or target=me.id or not exists(select from estate_online.players where id=target) then raise exception 'Проверь получателя и сумму';end if;
      update estate_online.players set cash=cash+amt where id=target;
    elsif -amt>(case when op='wallet' then me.wallet else me.savings end) then raise exception 'Недостаточно денег';end if;
    update estate_online.players set cash=cash-amt,wallet=wallet+case when op='wallet' then amt else 0 end,savings=savings+case when op='save' then amt else 0 end where id=me.id;
  when 'lease' then
    update estate_online.homes set leased=not leased,paid=clock_timestamp() where id=target and owner=me.id and leased=(args->>'was')::boolean;
    if not found then raise exception 'Обнови объект';end if;
  when 'repair','tax' then
    select * into h from estate_online.homes where id=target and owner=me.id;
    if not found then raise exception 'Нет объекта';end if;
    if op='repair' then
      if h.repairs>0 or h.price is not null or exists(select from estate_online.auctions where home_id=h.id) then raise exception 'Ремонт недоступен';end if;
      amt:=150000;
      update estate_online.homes set repairs=amt where id=h.id;
    else
      if h.taxday=today then raise exception 'Уже оплачено';end if;
      amt:=(array[2000,6000,4500])[h.kind];
      update estate_online.homes set taxday=today where id=h.id;
    end if;
    if me.cash<amt then raise exception 'Недостаточно денег';end if;
    update estate_online.players set cash=cash-amt where id=me.id;
  when 'quote','counter','agree','reject','deal' then
    if op='quote' then
      select * into h from estate_online.homes where id=target and price is not null and owner<>me.id and owner=(args->>'seller')::bigint and price=(args->>'asking')::int;
      if not found then raise exception 'Объявление изменилось';end if;
      update estate_online.terms set phase='closed' where home=h.id and buyer=me.id and phase in ('open','agreed');
      insert into estate_online.terms(home,seller,buyer,amount,actor,phase) values(h.id,h.owner,me.id,coalesce(amt,0),me.id,'open') returning * into d;
    else
      select * into d from estate_online.terms where id=target and me.id in (seller,buyer) and phase in ('open','agreed');
      if not found or d.amount is distinct from (args->>'expected')::bigint then raise exception 'Условия изменились. Обнови чат';end if;
      select * into h from estate_online.homes where id=d.home and owner=d.seller and price is not null;
      if not found then raise exception 'Лот уже недоступен';end if;
    end if;
    if op in ('quote','counter') then
      if amt is null or amt not between 100000 and h.price then raise exception 'Цена от 100 000 ₽ до цены продавца';end if;
      if op='counter' then
        if d.actor=me.id or d.phase<>'open' or amt=d.amount then raise exception 'Дождись ответа или измени сумму';end if;
        update estate_online.terms set actor=me.id,amount=amt where id=d.id;
      end if;
      txt:='Предложение · '||amt||' ₽';
    elsif op='reject' then
      update estate_online.terms set phase='closed' where id=d.id;txt:='Предложение отозвано';
    elsif op='agree' then
      if d.actor=me.id or d.phase<>'open' then raise exception 'Требуется ответ другой стороны';end if;
      update estate_online.terms set phase='agreed' where id=d.id;txt:='Цена согласована · '||d.amount||' ₽';
    else
      if d.buyer<>me.id or d.phase<>'agreed' or me.cash<d.amount then raise exception 'Проверь согласие продавца и баланс';end if;
      update estate_online.terms set phase='sold' where id=d.id;
      update estate_online.players set cash=cash-d.amount where id=d.buyer;
      update estate_online.players set cash=cash+d.amount where id=d.seller;
      perform set_config('estate.sale',d.amount::text,true);
      update estate_online.homes set owner=d.buyer,price=null,paid=clock_timestamp() where id=h.id;
      txt:='Сделка завершена · '||d.amount||' ₽';
    end if;
    insert into estate_online.messages(sender,recipient,body,listing) values(me.id,case when me.id=d.seller then d.buyer else d.seller end,txt||' · объект №'||d.home,d.home);
  end case;
  result:=estate_online.battle('state','{}');
 else
  result:=estate_online.battle(op,args);
 end if;
 if result ? 'new' then return result;end if;
 select * into strict me from estate_online.players where account=auth.uid();
 return result||jsonb_build_object('wallet',me.wallet,'savings',me.savings,
 'rooms',coalesce((select jsonb_agg(jsonb_build_object('id',r.id,'title',r.title)) from estate_online.rooms r where me.id=any(r.members)),'[]'),
 'mail',coalesce((select jsonb_agg(q order by q.id) from (select id,channel,sender,body,delta,at from estate_online.mail m where m.owner=me.id or (m.owner is null and (m.channel='c'||me.company or exists(select from estate_online.rooms r where m.channel='g'||r.id and me.id=any(r.members)))) order by id desc limit 150) q),'[]'),
 'terms',coalesce((select jsonb_agg(jsonb_build_object('id',t.id,'home',t.home,'kind',z.kind,'price',z.price,'amount',t.amount,'buyer',t.buyer,'seller',t.seller,'actor',t.actor,'phase',t.phase)) from estate_online.terms t join estate_online.homes z on z.id=t.home where me.id in (t.buyer,t.seller) and phase in ('open','agreed')),'[]'),
 'docs',coalesce((select jsonb_agg(jsonb_build_object('id',z.id,'paid',z.taxday is not distinct from today,'leased',z.leased,'cost',z.bought,'repair',z.repairs)) from estate_online.homes z where z.owner=me.id),'[]'));
end $$;
create function public.estate_phone(op text,args jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select estate_online.phone(op,args)$$;
revoke all on function estate_online.phone(text,jsonb),public.estate_phone(text,jsonb) from public,anon;
grant execute on function estate_online.phone(text,jsonb),public.estate_phone(text,jsonb) to authenticated;
create or replace function estate_online.play(op text, args jsonb) returns jsonb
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
   select sum(least(1440,floor(extract(epoch from (t-paid))/60))*case when leased then (array[18000,36000,70000])[kind]+case when repairs>0 then 5000 else 0 end else 0 end) into income from estate_online.homes where owner=p.id;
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
 'homes',coalesce((select jsonb_agg(jsonb_build_object('id',b.id,'kind',b.kind,'price',b.price,'rent',least(1440,floor(extract(epoch from (t-b.paid))/60))*case when b.leased then (array[18000,36000,70000])[b.kind]+case when b.repairs>0 then 5000 else 0 end else 0 end) order by b.id) from estate_online.homes b where b.owner=a.id),'[]'),
 'market',coalesce((select jsonb_agg(m) from (select b.id,b.kind,b.price,b.owner,s.nick from estate_online.homes b join estate_online.players s on s.id=b.owner where b.price is not null and b.owner<>a.id order by b.price,b.id limit 50)m),'[]'),
 'top',(select jsonb_agg(l) from (select nick,jobs from estate_online.players order by jobs desc,id limit 10)l))
 from estate_online.players a where a.id=p.id);
exception when unique_violation then raise exception 'Этот ник занят';
end $$;

