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
begin;
insert into estate_online.players(account,nick,cash) values
('11111111-1111-4111-8111-111111111111','Boss',200000000),('22222222-2222-4222-8222-222222222222','Mod',5000000),('33333333-3333-4333-8333-333333333333','Client',10000000);
insert into estate_online.controls(player,creator,staff) select id,true,true from estate_online.players where nick='Boss';
select set_config('qa.mod',(select id::text from estate_online.players where nick='Mod'),true);
set local role authenticated;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$declare s jsonb;begin
 s:=public.estate_world('state');
 if s->>'staff' is distinct from 'false' or s->>'admin' is not null then raise exception 'Leak';end if;
 begin perform public.estate_world('admpanel');raise exception using errcode='Q5001';exception when raise_exception then null;end;
 begin perform estate_online.hub('state','{}');raise exception using errcode='Q5002';exception when insufficient_privilege then null;end;
end$$;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$declare s jsonb;z bigint;begin
 s:=public.estate_world('admrights',jsonb_build_object('id',current_setting('qa.mod'),'permissions','["review","hide"]'::jsonb));
 perform public.estate_world('admstatistics','{"days":7}');
 perform public.estate_world('admgift',jsonb_build_object('id',current_setting('qa.mod'),'amount',500,'body','Prize','ticket','test'));
 perform public.estate_world('admpromo','{"code":"CITY","amount":700,"count":5,"days":1}');
 perform public.estate_world('admprice','{"id":0,"amount":51000}');
 s:=public.estate_world('land','{"title":"Test","id":2}');
 z:=(s#>>'{sites,0,id}')::bigint;
 perform public.estate_world('design',jsonb_build_object('id',z,'floors',8,'yard',3,'style',2,'layout',1));
 perform public.estate_world('publish',jsonb_build_object('id',z));
end$$;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$declare s jsonb;begin
 s:=public.estate_world('admpanel');
 if s->>'staff' is distinct from 'true' or s#>>'{admin,audit}' is not null then raise exception 'Permission error';end if;
 begin perform public.estate_world('admprice','{"id":0,"amount":1}');raise exception using errcode='Q5003';exception when raise_exception then null;end;
 s:=public.estate_world('redeem','{"code":"CITY"}');
 if s->>'cash' is distinct from '5001200' then raise exception 'gift mismatch';end if;
 begin perform public.estate_world('redeem','{"code":"CITY"}');raise exception using errcode='Q5004';exception when raise_exception then null;end;
 s:=public.estate_world('unit','{"id":1,"plan":1,"price":1800000}');
 if s#>>'{loans,0,total}' is distinct from '1620000' then raise exception 'loan mismatch';end if;
 perform public.estate_world('repay',jsonb_build_object('id',s#>>'{loans,0,id}','amount',54000));
end$$;
reset role;
update estate_online.loans5 set started=now()-interval '11 days';
set local role authenticated;
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
do $$declare s jsonb;begin
 s:=public.estate_world('state');
 if s#>>'{forced,0}' is null then raise exception 'auction missing';end if;
 perform public.estate_world('bid',jsonb_build_object('id',s#>>'{forced,0}','price',1800000));
end$$;
reset role;
update estate_online.auctions set ends_at=now()-interval '1 second';
set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
select public.estate_world('admrights',jsonb_build_object('id',current_setting('qa.mod'),'permissions','[]'::jsonb));
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$declare s jsonb;begin
 s:=public.estate_world('state');
 if s->>'staff' is distinct from 'false' or s#>>'{loans,0,closed}' is distinct from 'true' or s->>'cash' is distinct from '4820660' then raise exception 'settlement %',s->>'cash';end if;
end$$;
rollback;
begin;
insert into estate_online.players(account,nick,cash) values
('11111111-1111-4111-8111-111111111111','Host5',200000000),('22222222-2222-4222-8222-222222222222','Manager5',5000000),('33333333-3333-4333-8333-333333333333','Client5',10000000);
insert into estate_online.controls(player,creator,staff) select id,true,true from estate_online.players where nick='Host5';
insert into estate_online.panel5(player,rights) select id,'{review,hide}' from estate_online.players where nick='Manager5';
insert into estate_online.messages(sender,body) select id,'Hello' from estate_online.players where nick='Client5';
select set_config('qa.msg',(select id::text from estate_online.messages where body='Hello'),true);
select set_config('qa.client',(select id::text from estate_online.players where nick='Client5'),true);
set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
select public.estate_world('flag',jsonb_build_object('id',current_setting('qa.msg'),'choice','Спам'));
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$declare s jsonb;begin
 begin perform public.estate_world('admjudge',jsonb_build_object('id',current_setting('qa.msg'),'hours',24,'body','Rule'));raise exception using errcode='Q5005';exception when raise_exception then null;end;
 s:=public.estate_world('admlookup',jsonb_build_object('id',current_setting('qa.client')));
 if s#>>'{admin,cash}' is not null then raise exception 'finance leak';end if;
 perform public.estate_world('admjudge',jsonb_build_object('id',current_setting('qa.msg'),'hide',true,'body','Rule'));
end$$;
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
do $$declare s jsonb;begin
 s:=public.estate_world('state');
 perform public.estate_world('appeal',jsonb_build_object('id',s#>>'{penalties,0,id}','body','Please review'));
 s:=public.estate_world('unit','{"id":1,"plan":1,"price":1800000}');
 begin perform public.estate_play('list',jsonb_build_object('id',s#>>'{loans,0,asset}','price',2000000));raise exception using errcode='Q5006';exception when raise_exception then null;end;
end$$;
reset role;
update estate_online.loans5 set started=now()-interval '7 days';
set local role authenticated;
do $$declare s jsonb;begin
 s:=public.estate_world('state');
 if s#>>'{loans,0,warned}' is distinct from '7' or s#>>'{loans,0,fine}' is distinct from '540' then raise exception 'day seven';end if;
end$$;
reset role;
update estate_online.loans5 set started=now()-interval '9 days';
set local role authenticated;
do $$declare s jsonb;begin
 s:=public.estate_world('state');
 if s#>>'{loans,0,warned}' is distinct from '9' or s#>>'{loans,0,fine}' is distinct from '540' then raise exception 'day nine';end if;
 perform public.estate_world('repay',jsonb_build_object('id',s#>>'{loans,0,id}','amount',486540));
end$$;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$declare s jsonb;begin
 s:=public.estate_world('admpanel');
 perform public.estate_world('admreply',jsonb_build_object('id',s#>>'{admin,appeals,0,id}','body','Reviewed','revoke',true));
 perform public.estate_world('admmaintenance',jsonb_build_object('start',now()+interval '1 hour','amount',30,'body','Test','pause',true));
 perform public.estate_world('admcanceltech');
 perform public.estate_world('admblock',jsonb_build_object('id',current_setting('qa.client'),'on',true,'body','Test'));
end$$;
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
do $$begin
 begin perform public.estate_career('state');raise exception using errcode='Q5007';exception when raise_exception then null;end;
 if public.estate_world('state')->>'halt' is null then raise exception 'block failed';end if;
end$$;
rollback;
begin;
insert into estate_online.players(account,nick,cash) values
('11111111-1111-4111-8111-111111111111','Director',10000000),('22222222-2222-4222-8222-222222222222','Agent',1000000),('33333333-3333-4333-8333-333333333333','Purchaser',4000000);
insert into estate_online.homes(owner,kind,price,leased) select id,1,2050000,false from estate_online.players where nick='Director';
insert into estate_online.homes(owner,kind,leased) select id,2,false from estate_online.players where nick='Director';
select set_config('qa.boss',(select id::text from estate_online.players where nick='Director'),true);
select set_config('qa.agent',(select id::text from estate_online.players where nick='Agent'),true);
select set_config('qa.sale',(select id::text from estate_online.homes where kind=1),true);
select set_config('qa.flat',(select id::text from estate_online.homes where kind=2),true);
set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$declare s jsonb;begin
 perform public.estate_world('agency51','{"text":"Capital","id":2}');
 perform public.estate_world('branch51','{"id":3}');
 perform public.estate_world('ads51');
 s:=public.estate_world('hire51','{"id":1,"amount":60000}');
 perform set_config('qa.job',s#>>'{city51,jobs,0,id}',true);
 s:=public.estate_world('rentad51',jsonb_build_object('id',current_setting('qa.flat'),'amount',5000));
 perform set_config('qa.lease',s#>>'{city51,leases,0,id}',true);
end$$;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
select public.estate_world('request51',jsonb_build_object('id',current_setting('qa.job'),'kind','job','text','hire me'));
select public.estate_world('request51',jsonb_build_object('id',current_setting('qa.lease'),'kind','lease','text','ready'));
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
do $$declare s jsonb;begin
 s:=public.estate_world('state');
 if s#>'{city51,requests}'<>'[]' or s#>>'{city51,agencies,0,sales}' is not null then raise exception 'private data';end if;
end$$;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
select public.estate_world('offer51',jsonb_build_object('id',current_setting('qa.job'),'kind','job','person',current_setting('qa.agent')));
select public.estate_world('offer51',jsonb_build_object('id',current_setting('qa.lease'),'kind','lease','person',current_setting('qa.agent')));
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
do $$begin
 begin perform public.estate_world('signjob51',jsonb_build_object('id',current_setting('qa.job')));raise exception using errcode='Q5101';exception when raise_exception then null;end;
 begin perform public.estate_world('signlease51',jsonb_build_object('id',current_setting('qa.lease')));raise exception using errcode='Q5102';exception when raise_exception then null;end;
end$$;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
select public.estate_world('signjob51',jsonb_build_object('id',current_setting('qa.job')));
select public.estate_world('signlease51',jsonb_build_object('id',current_setting('qa.lease')));
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$begin
 perform public.estate_world('assign51',jsonb_build_object('id',current_setting('qa.job'),'person',current_setting('qa.sale')));
 begin perform public.estate_play('list',jsonb_build_object('id',current_setting('qa.flat'),'price',2000000));raise exception using errcode='Q5103';exception when raise_exception then null;end;
end$$;
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
select public.estate_world('trade',jsonb_build_object('id',current_setting('qa.sale'),'price',2050000,'seller',current_setting('qa.boss')));
reset role;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$declare s jsonb;begin
 for i in 1..4 loop
  perform public.estate_world('start');
  update estate_online.players set deadline=now()-interval '1 minute' where nick='Agent';
  s:=public.estate_world('finish');
 end loop;
 if s#>>'{city51,jobs,0,salary}' is distinct from '60000' or s#>>'{city51,jobs,0,fee}' is distinct from '61500' or s->>'cash' is distinct from '1321500' then raise exception 'payroll % %',s->>'cash',s#>'{city51,jobs}';end if;
 update estate_online.leases51 set started=now()-interval '5 minutes';
 s:=public.estate_world('closelease51',jsonb_build_object('id',current_setting('qa.lease')));
 if s->>'cash' is distinct from '1311500' or s#>>'{city51,leases,0,returned}' is distinct from '15000' then raise exception 'lease %',s->>'cash';end if;
end$$;
set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$declare d jsonb:=jsonb_build_object('id',current_setting('qa.job'),'amount',10000,'previous',0);begin
 perform public.estate_world('bonus51',d);
 begin perform public.estate_world('bonus51',d);raise exception using errcode='Q5104';exception when raise_exception then null;end;
end$$;
rollback;
begin;
insert into estate_online.players(account,nick,cash,jobs) values
('11111111-1111-4111-8111-111111111111','BankA',5000000,60),('22222222-2222-4222-8222-222222222222','BankB',100000,1);
insert into estate_online.homes(owner,kind) select id,1 from estate_online.players where nick='BankA';
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
set local role authenticated;
do $$declare s jsonb; a bigint; n text; j jsonb;begin
 s:=public.estate_world('debit52','{}');
 a:=s#>>'{bank52,assets,0,asset52}';
 n:=s#>>'{bank52,cards,0,num}';
 if a is null or n is null then raise exception 'missing card';end if;
 perform set_config('qa.num',n,true);
 perform set_config('qa.me',s->>'id',true);
 perform public.estate_world('premium52',jsonb_build_object('token',gen_random_uuid()));
 s:=public.estate_world('repair',jsonb_build_object('id',a));
 if (s->>'cash')::bigint is distinct from 4804500 then raise exception 'cashback %',s->>'cash';end if;
 j:=jsonb_build_object('asset',a,'amount',720000,'term',10,'kind',4,'bp',15,'token',gen_random_uuid());
 begin perform public.estate_world('borrow52',j||'{"amount":720001}');raise exception using errcode='Q5201';exception when raise_exception then null;end;
 s:=public.estate_world('borrow52',j);
 if s#>>'{loans,0,total}' is distinct from '730800' then raise exception 'debt';end if;
 begin perform public.estate_play('list',jsonb_build_object('id',a,'price',1200000));raise exception using errcode='Q5202';exception when raise_exception then null;end;
 s:=public.estate_world('repay',jsonb_build_object('id',s#>>'{loans,0,id}','amount',730800,'plan',1));
 if s->>'rating' is distinct from '742' then raise exception 'rating';end if;
 s:=public.estate_world('borrow52',j||jsonb_build_object('term',20,'kind',5,'bp',40,'token',gen_random_uuid()));
 if s#>>'{loans,0,total}' is distinct from '777600' then raise exception 'credit card';end if;
 s:=public.estate_world('deposit52',jsonb_build_object('term',7,'amount',100000,'token',gen_random_uuid()));
 if s#>>'{bank52,deposit,profit}' is distinct from '420' then raise exception 'deposit';end if;
 perform public.estate_world('close52',jsonb_build_object('due',s#>>'{bank52,deposit,due}','token',gen_random_uuid()));
end$$;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$declare s jsonb;j jsonb:=jsonb_build_object('by','card','target',current_setting('qa.num'),'amount',500,'id',current_setting('qa.me'),'token',gen_random_uuid());begin
 perform public.estate_world('debit52','{}');
 begin perform public.estate_world('borrow52',jsonb_build_object('kind',4,'asset',1,'amount',10000,'term',10,'bp',15,'token',gen_random_uuid()));raise exception using errcode='Q5203';exception when raise_exception then null;end;
 perform public.estate_world('send52',j);
 begin perform public.estate_world('send52',j);raise exception using errcode='Q5204';exception when raise_exception then null;end;
 s:=public.estate_world('page52','{"filter":3}');
 if s#>>'{bank52,rows,0,delta}' is distinct from '-500' then raise exception 'ledger';end if;
end$$;
rollback;
