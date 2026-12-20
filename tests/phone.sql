begin;
insert into estate_online.players(account,nick,cash) values
('11111111-1111-4111-8111-111111111111','Seller',100000),('22222222-2222-4222-8222-222222222222','Buyer',3000000),('33333333-3333-4333-8333-333333333333','Third',100000);
insert into estate_online.homes(owner,kind,price) values(1,2,2050000);
insert into estate_online.friendships values(1,2,true);
set local role authenticated;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
select public.estate_phone('room','{"ids":[1],"body":"Дом"}');
select public.estate_phone('say','{"channel":"g1","body":"Hi"}');
select public.estate_phone('quote','{"id":1,"seller":1,"asking":2050000,"amount":1900000}');
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
select public.estate_phone('counter','{"id":1,"expected":1900000,"amount":1950000}');
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
do $$declare s jsonb;begin
 s:=public.estate_phone('state');
 if s->'mail'<>'[]' or s->'terms'<>'[]' or s->'messages'<>'[]' then raise exception 'privacy';end if;
 begin perform public.estate_phone('agree','{"id":1,"expected":1950000}');raise exception 'bad';exception when others then if sqlerrm='bad' then raise;end if;end;
end $$;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
select public.estate_phone('agree','{"id":1,"expected":1950000}');
select public.estate_phone('deal','{"id":1,"expected":1950000}');
do $$begin begin perform public.estate_phone('deal','{"id":1,"expected":1950000}');raise exception 'bad';exception when others then if sqlerrm='bad' then raise;end if;end;end $$;
select public.estate_phone('save','{"amount":1000}');
select public.estate_phone('pay','{"id":1,"amount":50000}');
select public.estate_phone('repair','{"id":1}');
select public.estate_phone('tax','{"id":1}');
reset role;
do $$begin if (select cash from estate_online.players where id=2)<>843000 or (select cash from estate_online.players where id=1)<>2100000 or (select owner from estate_online.homes where id=1)<>2 then raise exception 'balance';end if;end $$;
update estate_online.homes set paid=now()-interval '2 minutes';
set local role authenticated;
do $$declare s jsonb;begin
 s:=public.estate_phone('rent');
 if (s->>'cash')::int<>925000 then raise exception 'rent';end if;
 perform public.estate_phone('lease','{"id":1,"was":true}');
end$$;
reset role;
update estate_online.homes set paid=now()-interval '2 minutes';
set local role authenticated;
do $$begin if public.estate_phone('state')#>>'{homes,0,rent}'<>'0' then raise exception 'vacant';end if;end$$;
select 'phone OK';
rollback;


