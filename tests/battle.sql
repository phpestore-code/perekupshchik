begin;
-- Run only against an isolated, freshly migrated scratch DB without the auth.users FK.
-- Player actions use the authenticated role. The fixture owner only advances dates.
do $$
begin
 if exists(select from estate_online.players) then raise exception 'Fresh scratch DB required'; end if;
 if has_function_privilege('anon','public.estate_battle(text,jsonb)','execute')
 or not has_function_privilege('authenticated','public.estate_battle(text,jsonb)','execute')
 or exists(
   select from pg_tables where schemaname='estate_online'
     and (not rowsecurity or has_table_privilege('authenticated',format('%I.%I',schemaname,tablename),'SELECT, INSERT, UPDATE, DELETE'))
 ) then raise exception 'Unexpected client grants or RLS disabled'; end if;
end $$;

set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$
declare s jsonb;
begin
 perform public.estate_play('create','{"nick":"First"}');
 perform public.estate_social('team','{"name":"Alpha"}');
 s:=public.estate_battle('state','{}');
 if s->>'id' is distinct from '1' or coalesce((s#>>'{battle,left}')::int,0) not between 1 and 604800
 or jsonb_array_length(s#>'{battle,districts}') is distinct from 3
 then raise exception '4.9 profile, weekly timer, or district count wrong'; end if;
 begin
   perform public.estate_battle('mission','{"district":4,"task":0}');
   raise exception using errcode='Q4101',message='Invalid district accepted';
 exception when raise_exception then null; end;
 begin
   perform public.estate_battle('mission','{"district":1,"task":-1}');
   raise exception using errcode='Q4102',message='Invalid task accepted';
 exception when raise_exception then null; end;
 s:=public.estate_battle('mission','{"district":1,"task":0}');
 if coalesce((s#>>'{battle,active,left}')::int,0) not between 1 and 15 then raise exception 'Task duration wrong'; end if;
 begin
   perform public.estate_battle('mission','{"district":1,"task":1}');
   raise exception using errcode='Q4103',message='Parallel task accepted';
 exception when raise_exception then null; end;
 begin
   perform public.estate_battle('collect','{}');
   raise exception using errcode='Q4104',message='Early task payout accepted';
 exception when raise_exception then null; end;
end$$;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$
begin
 perform public.estate_battle('create','{"nick":"Second"}');
 begin
   perform public.estate_battle('mission','{"district":1,"task":0}');
   raise exception using errcode='Q4105',message='Mission accepted without a company';
 exception when raise_exception then null; end;
 perform public.estate_battle('join','{"id":1}');
 perform public.estate_battle('mission','{"district":2,"task":2}');
end$$;
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
do $$
begin
 perform public.estate_battle('create','{"nick":"Third"}');
 perform public.estate_battle('team','{"name":"Bravo"}');
 perform public.estate_battle('mission','{"district":1,"task":3}');
end$$;
reset role;
update estate_online.missions set ready_at=clock_timestamp()-interval '1 second';
set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$
declare s jsonb;
begin
 s:=public.estate_battle('collect','{}');
 if not coalesce(s#>'{battle,districts}' @> '[{"id":1,"mine":40,"score":40,"counts":[1,0,0,0]}]',false)
 then raise exception 'First task score or counts wrong'; end if;
 begin
   perform public.estate_battle('collect','{}');
   raise exception using errcode='Q4106',message='Duplicate collection accepted';
 exception when raise_exception then null; end;
 perform public.estate_battle('mission','{"district":1,"task":1}');
end$$;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$
declare s jsonb;
begin
 s:=public.estate_battle('collect','{}');
 if not coalesce(s#>'{battle,districts}' @> '[{"id":1,"mine":0,"score":40},{"id":2,"mine":80,"score":80}]',false)
 then raise exception 'Personal and company scores not isolated'; end if;
end$$;
reset role;
update estate_online.missions set ready_at=clock_timestamp()-interval '1 second';
set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$begin
 perform public.estate_battle('collect','{}');
 perform public.estate_battle('mission','{"district":3,"task":0}');
end$$;
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
do $$begin
 perform public.estate_battle('collect','{}');
 perform public.estate_battle('mission','{"district":3,"task":1}');
end$$;
reset role;
update estate_online.missions set ready_at=clock_timestamp()-interval '1 second';
set local role authenticated;
do $$begin perform public.estate_battle('collect','{}'); end$$;
reset role;

-- Move the second contributor through 4.9 to verify legacy clients cannot carry tasks across companies.
set local role authenticated;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$
declare s jsonb;
begin
 perform public.estate_battle('mission','{"district":3,"task":1}');
 perform public.estate_social('leave','{}');
 perform public.estate_social('join','{"id":2}');
 s:=public.estate_battle('state','{}');
 if s#>>'{battle,locked}' is distinct from 'true' or s#>'{battle,active}' is distinct from 'null'::jsonb
 then raise exception '4.9 transfer retained active mission or lost lock'; end if;
 begin
   perform public.estate_battle('mission','{"district":3,"task":0}');
   raise exception using errcode='Q4107',message='Points farming after changing team';
 exception when raise_exception then null; end;
end$$;
reset role;
-- Simulate Monday. District 1 is tied at 100. Alpha reached it first.
update estate_online.battle_scores set week_start=week_start-7,reached=reached-interval '7 days';
update estate_online.missions set week_start=week_start-7,ready_at=ready_at-interval '7 days';
insert into estate_online.homes(owner,kind,paid) values(1,1,clock_timestamp()-interval '61 seconds');

set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$
declare s jsonb; prize bigint;
begin
 s:=public.estate_battle('state','{}');
 if not coalesce(s#>'{battle,districts}' @> '[{"id":1,"owner":"Alpha","mine":0,"score":0},{"id":2,"owner":"Alpha"},{"id":3,"owner":"Bravo"}]',false)
 or s#>'{battle,active}' is distinct from 'null'::jsonb
 or s#>>'{battle,bonus}' is distinct from '20'
 then raise exception 'Rollover, tie break, or bonus wrong, battle %',s->'battle'; end if;
 begin
   perform public.estate_battle('collect','{}');
   raise exception using errcode='Q4108',message='Expired weekly task paid out';
 exception when raise_exception then null; end;
 if jsonb_array_length(s#>'{battle,rewards}') is distinct from 1
 or s#>>'{battle,rewards,0,district}' is distinct from '1'
 then raise exception 'Incorrect personal rewards'; end if;
 prize:=(s#>>'{battle,rewards,0,id}')::bigint;
 perform set_config('qa.prize',prize::text,true);
 s:=public.estate_battle('rent','{}');
 if s->>'cash' is distinct from '121600' then raise exception 'Expected 18000 rent with 20 percent bonus, cash %',s->>'cash'; end if;
end$$;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$
declare s jsonb;
begin
 s:=public.estate_battle('state','{}');
 if s#>>'{battle,locked}' is distinct from 'false' or s#>>'{battle,bonus}' is distinct from '10'
 or jsonb_array_length(s#>'{battle,rewards}') is distinct from 1 or s#>>'{battle,rewards,0,district}' is distinct from '2'
 then raise exception 'Former member reward or new company bonus wrong'; end if;
 begin
   perform public.estate_battle('claim',jsonb_build_object('id',current_setting('qa.prize')::bigint));
   raise exception using errcode='Q4109',message='Another player claimed the prize';
 exception when raise_exception then null; end;
 s:=public.estate_battle('claim',jsonb_build_object('id',(s#>>'{battle,rewards,0,id}')::bigint));
 if s->>'cash' is distinct from '220000' or s#>>'{battle,prestige}' is distinct from '1'
 then raise exception 'Claim after team transfer incorrect'; end if;
end$$;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$
declare s jsonb; args jsonb:=jsonb_build_object('id',current_setting('qa.prize')::bigint);
begin
 perform public.estate_battle('claim',args);
 begin
   perform public.estate_battle('claim',args);
   raise exception using errcode='Q4110',message='Claim accepted twice';
 exception when raise_exception then null; end;
 s:=public.estate_battle('state','{}');
 if s->>'cash' is distinct from '241600' or s#>>'{battle,prestige}' is distinct from '1'
 or jsonb_array_length(s#>'{battle,rewards}') is distinct from 0
 then raise exception 'Payout or duplicate prevention failed'; end if;
end$$;
reset role;
select '4.10 battle smoke checks passed' as status;
rollback;
