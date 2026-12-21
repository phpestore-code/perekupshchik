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



-- Run only on an isolated CI database after phone fixtures roll back.
begin;
do $$begin if exists(select from estate_online.players) then raise exception 'Expected empty sandbox'; end if; end$$;
insert into estate_online.players(account,nick,cash) values
('11111111-1111-4111-8111-111111111111','Leader',900000),
('22222222-2222-4222-8222-222222222222','Member',900000);
set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$
declare s jsonb;
begin
 s:=public.estate_phone('team','{"name":"Sky"}');
 perform set_config('qa.team',s->>'company',true);
 if jsonb_array_length(s#>'{battle,districts}') is distinct from 7 then raise exception 'District count'; end if;
 perform public.estate_phone('mission','{"district":7,"task":3}');
 perform public.estate_phone('build','{"district":7}');
end$$;
reset role;
update estate_online.missions set ready_at=clock_timestamp()-interval '1 second';
set local role authenticated;
do $$
declare s jsonb;
begin
 s:=public.estate_phone('collect','{}');
 if s#>>'{battle,districts,6,mine}' is distinct from '110' then raise exception 'District points'; end if;
 begin
  perform public.estate_phone('collect','{}');
  raise exception using errcode='Q4120',message='Duplicate score';
 exception when raise_exception then null;end;
end$$;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$
begin
 perform public.estate_phone('join',jsonb_build_object('id',current_setting('qa.team')::bigint));
 begin
  perform public.estate_phone('build','{"district":6}');
  raise exception using errcode='Q4121',message='Conflicting site allowed';
 exception when raise_exception then null;end;
 perform public.estate_phone('build','{"district":7}');
end$$;
reset role;
update estate_online.players set contribution=8 where nick='Leader';
update estate_online.players set last_build=null;
set local role authenticated;
do $$
declare s jsonb;
begin
 s:=public.estate_phone('build','{"district":7}');
 if s#>>'{battle,districts,6,skyline,0,count}' is distinct from '1' or s#>>'{battle,site}' is not null then raise exception 'Building not recorded'; end if;
end$$;
reset role;
update estate_online.battle_scores set week_start=week_start-7;
set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$
declare s jsonb; prize jsonb;
begin
 s:=public.estate_phone('state','{}');
 if s#>>'{battle,districts,6,history,0,name}' is distinct from 'Sky' or s#>>'{battle,rewards,0,mine}' is distinct from '110' then raise exception 'Missing victory'; end if;
 prize:=jsonb_build_object('id',s#>>'{battle,rewards,0,id}');
 perform public.estate_phone('claim',prize);
 begin
  perform public.estate_phone('claim',prize);
  raise exception using errcode='Q4122',message='Duplicate reward';
 exception when raise_exception then null;end;
end$$;
rollback;
begin;
insert into estate_online.players(account,nick) values
('11111111-1111-4111-8111-111111111111','Host'),('22222222-2222-4222-8222-222222222222','Author'),('33333333-3333-4333-8333-333333333333','Reader');
insert into estate_online.controls(player,staff,creator) select id,true,true from estate_online.players where nick='Host';
set local role authenticated;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
select public.estate_hub('send','{"body":"hello"}');
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
do $$declare s jsonb; mid bigint;begin
 s:=public.estate_hub('state');
 mid:=(s#>>'{messages,0,id}')::bigint;
 s:=public.estate_hub('flag',jsonb_build_object('id',mid,'choice','Спам'));
 if s->'flags'<>'[]' then raise exception 'privacy';end if;
 begin perform public.estate_hub('resolve',jsonb_build_object('id',mid,'choice','mute'));raise exception using errcode='Q4131';exception when raise_exception then null;end;
 s:=public.estate_hub('daily');
 if s->>'cash'<>'110000' then raise exception 'bad payout';end if;
 begin perform public.estate_hub('daily');raise exception using errcode='Q4132';exception when raise_exception then null;end;
 perform public.estate_hub('privacy','{"enabled":true}');
end$$;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$declare s jsonb;begin
 s:=public.estate_hub('state');
 if s->>'creator' is distinct from 'true' or s#>>'{flags,0,original}' is distinct from 'hello' then raise exception 'missing report';end if;
 perform public.estate_hub('resolve',jsonb_build_object('id',s#>>'{flags,0,message}','choice','mute'));
end$$;
reset role;
do $$declare a bigint; r bigint;begin
 select id into a from estate_online.players where nick='Author';
 select id into r from estate_online.players where nick='Reader';
 begin insert into estate_online.messages(sender,body) values(a,'test');raise exception using errcode='Q4133';exception when raise_exception then null;end;
 begin insert into estate_online.messages(sender,recipient,body) values(a,r,'test');raise exception using errcode='Q4134';exception when raise_exception then null;end;
end$$;
rollback;
begin;
insert into estate_online.players(account,nick,cash) values('11111111-1111-4111-8111-111111111111','Broker',1000000);
set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$declare s jsonb; ans jsonb; begin
 s:=public.estate_career('contract','{"kind":2}');
 ans:=jsonb_build_object('due',s#>>'{assignment,due}','value',(s#>>'{assignment,a}')::int*(s#>>'{assignment,b}')::int*1000);
 perform public.estate_career('answer',ans);
 begin perform public.estate_career('answer',ans);raise exception using errcode='Q4141';exception when raise_exception then null;end;
 begin perform public.estate_career('finish');raise exception using errcode='Q4142';exception when raise_exception then null;end;
end$$;
reset role;
update estate_online.players set deadline=now()-interval '1 second';
update estate_online.assignments set due=now()-interval '1 second';
set local role authenticated;
do $$declare s jsonb;begin
 s:=public.estate_career('finish');
 if s->>'cash' is distinct from '1060000' or s#>>'{career,wins}' is distinct from '1' then raise exception 'bonus error';end if;
 begin perform public.estate_career('finish');raise exception using errcode='Q4143';exception when raise_exception then null;end;
 perform public.estate_career('team','{"name":"Skyline"}');
end$$;
reset role;
update estate_online.players set contribution=9;
set local role authenticated;
do $$declare s jsonb;begin
 s:=public.estate_career('build','{"district":3}');
 if s#>>'{receipts,0,shares}' is distinct from '10' or s#>>'{receipts,0,district}' is distinct from '3' then raise exception 'receipt missing';end if;
end$$;
rollback;
