-- 4.13. No automatic assignment of staff privileges.
create table estate_online.controls(
 player bigint primary key references estate_online.players on delete cascade,
 staff boolean not null default false, creator boolean not null default false check(not creator or staff), muted_until timestamptz, daily date,
 friends_only boolean not null default false);
create unique index one_creator413 on estate_online.controls(creator) where creator;
create table estate_online.flags(
 id bigint generated always as identity primary key,
 reporter bigint not null references estate_online.players on delete cascade,
 message bigint not null references estate_online.messages on delete cascade,
 reason text not null, original text not null, verdict text, reviewer bigint, reviewed_at timestamptz,
 unique(reporter,message));
alter table estate_online.controls enable row level security;
alter table estate_online.flags enable row level security;
revoke all on estate_online.controls,estate_online.flags from public,anon,authenticated;
create index pending_flags413 on estate_online.flags(id) where verdict is null;
create function estate_online.guard413() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.recipient is null then
  if exists(select from estate_online.controls where player=new.sender and muted_until>now()) then raise exception 'Отправка в общий чат временно ограничена';end if;
  if exists(select from estate_online.messages where sender=new.sender and recipient is null and sent>now()-interval '30 seconds' and lower(btrim(body))=lower(btrim(new.body))) then raise exception 'Подожди 30 секунд перед повтором сообщения';end if;
 elsif (new.listing is null or coalesce(current_setting('estate.action',true),'') not in ('quote','counter','agree','reject','deal')) and exists(select from estate_online.controls where player=new.recipient and friends_only)
 and not exists(select from estate_online.friendships f where least(f.sender,f.recipient)=least(new.sender,new.recipient) and greatest(f.sender,f.recipient)=greatest(new.sender,new.recipient) and f.accepted)
 then raise exception 'Игрок принимает сообщения только от друзей';end if;
 return new;
end$$;
create trigger chat413 before insert on estate_online.messages for each row execute function estate_online.guard413();
create function estate_online.extend413() returns trigger language plpgsql set search_path='' as $$
begin
 new.ends_at:=greatest(new.ends_at,clock_timestamp()+interval '10 seconds');
 return new;
end$$;
create trigger bid413 before update of bidder on estate_online.auctions for each row execute function estate_online.extend413();
revoke all on function estate_online.guard413(), estate_online.extend413() from public,anon,authenticated;

create function estate_online.hub(op text,args jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare
 uid bigint; target bigint; choice text; s jsonb; m estate_online.messages;
 cfg estate_online.controls; today date:=(now() at time zone 'UTC')::date;
begin
 if auth.uid() is null then raise exception 'Войди в аккаунт'; end if;
 perform pg_advisory_xact_lock(4800048);
 select id into uid from estate_online.players where account=auth.uid();
 if op in ('flag','resolve','daily','privacy') then
  if uid is null then raise exception 'Создай профиль';end if;
  insert into estate_online.controls(player) values(uid) on conflict do nothing;
  target:=(args->>'id')::bigint;choice:=args->>'choice';
  case op
  when 'daily' then
   update estate_online.controls set daily=today where player=uid and daily is distinct from today;
   if not found then raise exception 'Сегодня награда уже получена';end if;
   perform set_config('estate.action','daily',true);
   update estate_online.players set cash=cash+10000 where id=uid;
  when 'privacy' then
   update estate_online.controls set friends_only=(args->>'enabled')::boolean where player=uid;
  when 'flag' then
   select * into m from estate_online.messages where id=target and recipient is null and sender<>uid and body<>'[Сообщение скрыто]';
   if not found or choice is null or choice not in ('Спам','Оскорбление','Обман') then raise exception 'Жалоба недоступна';end if;
   insert into estate_online.flags(reporter,message,reason,original) values(uid,target,choice,m.body) on conflict do nothing;
   if not found then raise exception 'Ты уже подал жалобу';end if;
  when 'resolve' then
   if not exists(select from estate_online.controls where player=uid and staff) then raise exception 'Нет доступа';end if;
   select * into m from estate_online.messages where id=target and recipient is null and sender<>uid;
   if not found or choice is null or choice not in ('hide','mute','dismiss') then raise exception 'Действие недоступно';end if;
   update estate_online.flags set verdict=choice,reviewer=uid,reviewed_at=now() where message=target and verdict is null;
   if not found then raise exception 'Жалоба уже рассмотрена';end if;
   if choice<>'dismiss' then
    update estate_online.messages set body='[Сообщение скрыто]',listing=null where id=target;
    if choice='mute' then
     insert into estate_online.controls(player,muted_until) values(m.sender,now()+interval '15 minutes')
     on conflict(player) do update set muted_until=excluded.muted_until;
    end if;
    insert into estate_online.mail(owner,channel,body) values(m.sender,'gov',case when choice='mute' then 'Сообщение скрыто. Общий чат ограничен на 15 минут.' else 'Модератор скрыл сообщение в общем чате.' end);
   end if;
  end case;
  s:=estate_online.phone('state','{}');
 else
  s:=estate_online.phone(op,args);
 end if;
 if s ? 'new' then return s;end if;
 select id into strict uid from estate_online.players where account=auth.uid();
 select * into cfg from estate_online.controls where player=uid;
 return s||jsonb_build_object('dailyReady',cfg.daily is distinct from today,'friendsOnly',coalesce(cfg.friends_only,false),'mutedUntil',cfg.muted_until,
 'creator',coalesce(cfg.creator,false),'staff',coalesce(cfg.staff,false),'flags',case when cfg.staff then coalesce((select jsonb_agg(q) from
 (select f.message,f.reason,f.original,msg.sender from estate_online.flags f join estate_online.messages msg on msg.id=f.message where f.verdict is null and msg.recipient is null and msg.sender<>uid order by f.id limit 50) q),'[]'::jsonb) else '[]'::jsonb end);
end$$;
create function public.estate_hub(op text,args jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select estate_online.hub(op,args)$$;
revoke all on function estate_online.hub(text,jsonb),public.estate_hub(text,jsonb) from public,anon;
grant execute on function estate_online.hub(text,jsonb),public.estate_hub(text,jsonb) to authenticated;
