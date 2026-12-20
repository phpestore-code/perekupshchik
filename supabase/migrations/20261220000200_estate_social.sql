-- 4.9 reuses 4.8 wallets, property records, work and rent. Only the RPCs can access gameplay tables.
create table estate_online.companies(
 id bigint generated always as identity primary key,
 name text not null,
 completed integer not null default 0
);
create unique index company_name_key on estate_online.companies(lower(name));
alter table estate_online.players
 add column seen timestamptz,
 add column last_build timestamptz,
 add column avatar smallint not null default 0 check(avatar between 0 and 3),
 add column company bigint references estate_online.companies,
 add column contribution integer not null default 0 check(contribution>=0);
create index players_company on estate_online.players(company);
create index players_seen on estate_online.players(seen desc);

create table estate_online.friendships(
 sender bigint references estate_online.players on delete cascade not null,
 recipient bigint references estate_online.players on delete cascade not null,
 accepted boolean not null default false,
 check(sender<>recipient)
);
create unique index friend_pair on estate_online.friendships(least(sender,recipient),greatest(sender,recipient));
create index friends_sender on estate_online.friendships(sender);
create index friends_recipient on estate_online.friendships(recipient);

create table estate_online.messages(
 id bigint generated always as identity primary key,
 sender bigint references estate_online.players on delete cascade not null,
 recipient bigint references estate_online.players on delete cascade,
 body text not null,
 sent timestamptz not null default clock_timestamp(),
 listing bigint references estate_online.homes on delete set null,
 check(sender<>recipient)
);
create index messages_to on estate_online.messages(recipient,id desc);
create index messages_from on estate_online.messages(sender,id desc);
create index messages_listing on estate_online.messages(listing) where listing is not null;

create table estate_online.auctions(
 id bigint generated always as identity primary key,
 home_id bigint unique not null references estate_online.homes on delete restrict,
 seller bigint not null references estate_online.players on delete restrict,
 bidder bigint references estate_online.players on delete restrict,
 price bigint not null check(price>0),
 ends_at timestamptz not null,
 check(seller<>bidder)
);
create index auctions_deadline on estate_online.auctions(ends_at);
create index auctions_seller on estate_online.auctions(seller);
create index auctions_bidder on estate_online.auctions(bidder);
create table estate_online.bids(
 id bigint generated always as identity primary key,
 auction bigint not null references estate_online.auctions on delete cascade,
 bidder bigint not null references estate_online.players on delete cascade,
 price bigint not null check(price>0)
);
create index auction_history on estate_online.bids(auction,id desc);
create index bids_player on estate_online.bids(bidder);

alter table estate_online.companies enable row level security;
alter table estate_online.friendships enable row level security;
alter table estate_online.messages enable row level security;
alter table estate_online.auctions enable row level security;
alter table estate_online.bids enable row level security;
revoke all on all tables in schema estate_online from public, anon, authenticated;
revoke all on all sequences in schema estate_online from public, anon, authenticated;

-- 4.8 clients can still collect rent, but cannot simultaneously sell a home on the direct market.
create function estate_online.guard_lot() returns trigger
language plpgsql security invoker set search_path='' as $$
begin
 if exists(select from estate_online.auctions where home_id=new.id) then
   raise exception 'Этот объект уже выставлен на торги';
 end if;
 return new;
end $$;
revoke all on function estate_online.guard_lot() from public,anon,authenticated;
create trigger protect_lot before update of owner,price on estate_online.homes
for each row execute function estate_online.guard_lot();

create function estate_online.social(op text,args jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare
 uid uuid:=auth.uid();
 me estate_online.players;
 lot estate_online.auctions;
 stamp timestamptz;
 cutoff timestamptz;
 target bigint;
 amount bigint;
 item bigint;
 company_id bigint;
 label text;
 result jsonb;
begin
 if uid is null then raise exception 'Войди в игру'; end if;
 -- Use the same transaction lock as 4.8, including for refunds and lease settlement.
 perform pg_advisory_xact_lock(4800048);
 stamp:=clock_timestamp();
 cutoff:=stamp-interval '45 seconds';
 if op='create' then perform estate_online.play('create',args); end if;
 select * into me from estate_online.players where account=uid;
 if not found then return '{"new":true}'::jsonb; end if;
 -- Closing a lot, paying the seller and transferring title are a single transaction.
 for lot in delete from estate_online.auctions where ends_at<=stamp returning * loop
   if lot.bidder is not null then
     update estate_online.homes set owner=lot.bidder,paid=stamp,price=null
       where id=lot.home_id and owner=lot.seller;
     if not found then raise exception 'Невозможно передать объект'; end if;
     update estate_online.players set cash=cash+lot.price where id=lot.seller;
   end if;
 end loop;
 update estate_online.players set seen=stamp where id=me.id and (seen is null or seen<stamp-interval '8 seconds');
 target:=(args->>'id')::bigint;
 case op
 when 'avatar' then
   if coalesce((args->>'avatar')::int,-1) not between 0 and 3 then raise exception 'Выбери аватар'; end if;
   update estate_online.players set avatar=(args->>'avatar')::int where id=me.id;
 when 'friend','unfriend' then
   if target=me.id or not exists(select from estate_online.players where id=target) then raise exception 'Выбери игрока'; end if;
   if op='friend' then
     update estate_online.friendships set accepted=true where sender=target and recipient=me.id;
     if not found then
       insert into estate_online.friendships(sender,recipient) values(me.id,target) on conflict do nothing;
     end if;
   else
     delete from estate_online.friendships where (sender=target and recipient=me.id) or (sender=me.id and recipient=target);
   end if;
 when 'send' then
   target:=(args->>'recipient')::bigint;
   label:=btrim(args->>'body');
   item:=(args->>'home')::bigint;
   if target is not null and (target=me.id or not exists(select from estate_online.players where id=target)) then
     raise exception 'Выбери получателя';
   end if;
   if coalesce(length(label),0) not between 1 and 300 or label !~ '[^[:space:]]' then
     raise exception 'Сообщение должно содержать от 1 до 300 символов';
   end if;
   if exists(select from estate_online.messages where sender=me.id and sent>stamp-interval '1 second') then
     raise exception 'Подожди секунду перед отправкой';
   end if;
   if item is not null and not exists(select from estate_online.homes where id=item and owner=me.id and price is not null) then
     raise exception 'Прикрепить можно только своё активное объявление';
   end if;
   insert into estate_online.messages(sender,recipient,body,sent,listing) values(me.id,target,label,stamp,item);
 when 'auction' then
   amount:=(args->>'price')::bigint;
   if coalesce(amount,0) not between 100000 and 20000000 then raise exception 'Начальная цена от 100 тысяч до 20 млн ₽'; end if;
   if not exists(select from estate_online.homes where id=target and owner=me.id and price is null)
      or exists(select from estate_online.auctions where home_id=target) then
      raise exception 'Для торгов нужен свой объект без активных объявлений';
   end if;
   insert into estate_online.auctions(home_id,seller,price,ends_at) values(target,me.id,amount,stamp+interval '180 seconds');
 when 'bid' then
   select * into lot from estate_online.auctions where id=target;
   if not found then raise exception 'Торги закончились. Обнови экран'; end if;
   if lot.seller=me.id or lot.bidder=me.id then raise exception 'Нельзя делать ставку за себя'; end if;
   amount:=(args->>'price')::bigint;
   if amount is distinct from (lot.price+case when lot.bidder is null then 0 else 50000 end) then
     raise exception 'Ставка изменилась. Обнови экран';
   end if;
   update estate_online.players set cash=cash-amount where id=me.id and cash>=amount;
   if not found then raise exception 'Недостаточно денег'; end if;
   update estate_online.players set cash=cash+lot.price where id=lot.bidder;
   update estate_online.auctions set bidder=me.id,price=amount where id=target;
   insert into estate_online.bids(auction,bidder,price) values(target,me.id,amount);
 when 'team','join' then
   if me.company is not null then raise exception 'Сначала выйди из текущей компании'; end if;
   if op='team' then
     label:=btrim(args->>'name');
     if coalesce(label,'') !~ '^[A-Za-zА-Яа-яЁё0-9 _-]{3,24}$' then raise exception 'Название компании от 3 до 24 символов'; end if;
     insert into estate_online.companies(name) values(label) on conflict do nothing returning id into company_id;
     if company_id is null then raise exception 'Такое название уже занято'; end if;
   else
     if not exists(select from estate_online.companies where id=target) then raise exception 'Компания недоступна'; end if;
     company_id:=target;
   end if;
   update estate_online.players set company=company_id where id=me.id;
 when 'leave' then
   if me.contribution>0 then raise exception 'Сначала закончи стройку, чтобы получить выплату'; end if;
   update estate_online.players set company=null where id=me.id;
   delete from estate_online.companies where id=me.company and not exists(select from estate_online.players where company=me.company);
 when 'build' then
   if me.company is null then raise exception 'Вступи в компанию'; end if;
   if me.last_build>stamp-interval '10 seconds' then raise exception 'Между взносами нужно подождать 10 секунд'; end if;
   update estate_online.players set cash=cash-50000,contribution=contribution+1,last_build=stamp where id=me.id and cash>=50000;
   if not found then raise exception 'Недостаточно денег'; end if;
   if (select sum(contribution) from estate_online.players where company=me.company)=10 then
     update estate_online.players set cash=cash+contribution*65000,contribution=0 where company=me.company;
     update estate_online.companies set completed=completed+1 where id=me.company;
   end if;
 when 'create','state' then null;
 else
   result:=estate_online.play(op,args);
 end case;
 if result is null then result:=estate_online.play('state','{}'); end if;
 select * into me from estate_online.players where id=me.id;

 return result||jsonb_build_object(
   'avatar',me.avatar,'company',me.company,'contribution',me.contribution,
   'buildLeft',greatest(0,ceil(extract(epoch from (me.last_build+interval '10 seconds'-stamp)))),
   'online',(select count(*) from estate_online.players where seen>cutoff),
   'people',(select jsonb_agg(r) from (
      select p.id,p.nick,p.avatar,coalesce(p.seen>cutoff,false) as online,p.jobs,
       (select count(*) from estate_online.homes h where h.owner=p.id) as homes,
       case when f.accepted then 'yes' when f.sender=me.id then 'sent' when f.recipient=me.id then 'incoming' else 'none' end as friend
      from estate_online.players p left join estate_online.friendships f on
       (f.sender=me.id and f.recipient=p.id) or (f.recipient=me.id and f.sender=p.id)
      order by p.seen desc nulls last,p.id
   )r),
   'messages',coalesce((select jsonb_agg(r order by r.id) from (
      (select m.id,m.sender,m.recipient,m.body,m.listing as home,m.sent as "at" from estate_online.messages m
       where m.recipient is null order by m.id desc limit 50)
      union all
      (select m.id,m.sender,m.recipient,m.body,m.listing as home,m.sent as "at" from estate_online.messages m
       where m.recipient is not null and (m.sender=me.id or m.recipient=me.id) order by m.id desc limit 50)
   )r),'[]'::jsonb),
   'lots',coalesce((select jsonb_agg(r) from (
     select a.id,a.home_id as home,h.kind,a.seller,a.price,a.bidder,ceil(extract(epoch from (a.ends_at-stamp))) as "left",
       coalesce((select jsonb_agg(hist) from
         (select b.bidder as player,b.price as amount from estate_online.bids b where b.auction=a.id order by b.id desc limit 10)hist),'[]'::jsonb) as bids
     from estate_online.auctions a join estate_online.homes h on h.id=a.home_id order by a.ends_at,a.id
   )r),'[]'::jsonb),
   'companies',coalesce((select jsonb_agg(r) from (
      select c.id,c.name,c.completed,sum(p.contribution)*10 as progress,jsonb_agg(p.id order by p.id) as members
      from estate_online.companies c join estate_online.players p on p.company=c.id group by c.id order by c.id
   )r),'[]'::jsonb)
 );
end $$;

create function public.estate_social(op text,args jsonb default '{}') returns jsonb
language sql security invoker set search_path='' as $$select estate_online.social(op,args)$$;
revoke all on function estate_online.social(text,jsonb),public.estate_social(text,jsonb) from public,anon;
grant execute on function estate_online.social(text,jsonb),public.estate_social(text,jsonb) to authenticated;
