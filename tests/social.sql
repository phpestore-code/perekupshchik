begin;
-- Scratch database only. Both migrations must have just been applied,
-- with the FK to auth.users omitted in the scratch copy of 4.8.
-- Each player action executes with the authenticated role.
do $$
begin
 if exists(select from estate_online.players) then
   raise exception 'Fresh scratch DB required';
 end if;
 if has_function_privilege('anon','public.estate_social(text,jsonb)','execute')
 or not has_function_privilege('authenticated','public.estate_social(text,jsonb)','execute')
 or exists(
   select from pg_tables where schemaname='estate_online'
     and (not rowsecurity or has_table_privilege('authenticated',format('%I.%I',schemaname,tablename),'SELECT, INSERT, UPDATE, DELETE'))
 ) then raise exception 'Unexpected client grants or RLS disabled'; end if;
end $$;

set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$
begin
 if (public.estate_play('create','{"nick":"Seller"}')->>'id')::int is distinct from 1 then
   raise exception 'Expected fresh identity sequence';
 end if;
end $$;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$begin perform public.estate_social('create','{"nick":"Buyer"}'); end$$;
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
do $$begin perform public.estate_social('create','{"nick":"Third"}'); end$$;
reset role;
update estate_online.players set cash=5000000;
insert into estate_online.homes(owner,kind) values(1,2),(1,1);

-- Existing 4.8 profile, reciprocal friendship, visibility boundary and legacy listing.
set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$
declare s jsonb;
begin
 s:=public.estate_social('avatar','{"avatar":3}');
 if s->>'nick' is distinct from 'Seller' or s->>'avatar' is distinct from '3'
    or jsonb_array_length(s->'homes') is distinct from 2 then
   raise exception '4.8 profile missing after upgrade';
 end if;
 s:=public.estate_social('friend','{"id":2}');
 if not coalesce(s->'people' @> '[{"id":2,"friend":"sent"}]',false) then raise exception 'Friend invitation'; end if;
 perform public.estate_play('list','{"id":2,"price":1300000}');
 s:=public.estate_social('send','{"body":"PublicTest","home":2,"recipient":null}');
 if not coalesce(s->'messages' @> '[{"body":"PublicTest","home":2,"sender":1}]',false) then raise exception 'Listing was not shared'; end if;
end$$;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$
declare s jsonb;
begin
 s:=public.estate_social('friend','{"id":1}');
 if not coalesce(s->'people' @> '[{"id":1,"friend":"yes"}]',false) then raise exception 'Reciprocal friendship'; end if;
 perform public.estate_social('send','{"recipient":1,"body":"OnlyForSeller"}');
end$$;
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
do $$
declare s jsonb;
begin
 s:=public.estate_social('state','{}');
 if not coalesce(s->'messages' @> '[{"body":"PublicTest","sender":1}]',false)
 or s::text like '%OnlyForSeller%' then raise exception 'Public/private messages not isolated'; end if;
end$$;

-- Auction escrow and protection against incompatible 4.8 actions.
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$
declare s jsonb;
begin
 s:=public.estate_social('auction','{"id":1,"price":2000000}');
 if not coalesce(s->'messages' @> '[{"body":"OnlyForSeller","recipient":1,"sender":2}]',false) then raise exception 'DM missing'; end if;
 if not coalesce(s->'lots' @> '[{"id":1,"seller":1,"home":1,"price":2000000}]',false) then raise exception 'Auction missing'; end if;
 begin
   perform public.estate_play('list','{"id":1,"price":100000}');
   raise exception using errcode='Q4901',message='4.8 listing bypassed auction';
 exception when raise_exception then null; end;
 begin
   perform public.estate_social('bid','{"id":1,"price":2000000}');
   raise exception using errcode='Q4902',message='Seller bid on own lot';
 exception when raise_exception then null; end;
end$$;
set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
do $$
declare s jsonb;
begin
 s:=public.estate_social('bid','{"id":1,"price":2000000}');
 if s->>'cash' is distinct from '3000000' then raise exception 'First bid not reserved'; end if;
 begin
   perform public.estate_social('bid','{"id":1,"price":2000000}');
   raise exception using errcode='Q4903',message='Duplicate bid accepted';
 exception when raise_exception then null; end;
end$$;
set local request.jwt.claim.sub='33333333-3333-4333-8333-333333333333';
do $$
declare s jsonb;
begin
 begin
   perform public.estate_social('bid','{"id":1,"price":2000000}');
   raise exception using errcode='Q4904',message='Stale bid accepted';
 exception when raise_exception then null; end;
 s:=public.estate_social('bid','{"id":1,"price":2050000}');
 if s->>'cash' is distinct from '2950000' then raise exception 'Second bid not reserved'; end if;
end$$;
reset role;
do $$begin
 if (select cash from estate_online.players where id=2) is distinct from 5000000 then raise exception 'Outbid user not fully refunded'; end if;
end$$;
update estate_online.auctions set ends_at=clock_timestamp()-interval '1 second';
set local role authenticated;
do $$begin
 perform public.estate_social('state','{}');
 perform public.estate_social('state','{}');
end$$;
reset role;
do $$begin
 if (select owner from estate_online.homes where id=1) is distinct from 3
 or (select cash from estate_online.players where id=1) is distinct from 7050000
 or (select sum(cash) from estate_online.players) is distinct from 15000000
 then raise exception 'Auction settlement not exact'; end if;
end$$;

-- Complete a 30/70 co-investment and check that the profit follows shares.
set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
do $$
declare s jsonb;
begin
 perform public.estate_social('team','{"name":"Высота"}');
 s:=public.estate_social('build','{}');
 if coalesce((s->>'buildLeft')::int,0) not between 1 and 10
    or s->>'cash' is distinct from '7000000' then raise exception 'First construction payment or cooldown wrong'; end if;
 begin
   perform public.estate_social('build','{}');
   raise exception using errcode='Q4906',message='Double-tap bypassed construction cooldown';
 exception when raise_exception then null; end;
 begin
   perform public.estate_social('leave','{}');
   raise exception using errcode='Q4905',message='Contributor could leave with outstanding capital';
 exception when raise_exception then null; end;
end$$;
reset role;
-- Fast-forward the scratch clock between steps. Keep all RPC calls under
-- the authenticated role and only reset the timestamp as fixture owner.
do $$
declare s jsonb;
begin
 for i in 2..10 loop
   if i=4 then
     set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
     set local role authenticated;
     perform public.estate_social('join','{"id":1}');
     reset role;
   end if;
   update estate_online.players set last_build=clock_timestamp()-interval '11 seconds';
   set local role authenticated;
   s:=public.estate_social('build','{}');
   reset role;
 end loop;
 set local role authenticated;
 if not coalesce(s->'companies' @> '[{"progress":0,"id":1}]',false) then raise exception 'Cycle did not reset'; end if;
 perform public.estate_social('leave','{}');
end$$;
reset role;
do $$begin
 if (select cash from estate_online.players where id=1) is distinct from 7095000
 or (select cash from estate_online.players where id=2) is distinct from 5105000
 or (select sum(cash) from estate_online.players) is distinct from 15150000
 then raise exception 'Company payout or cash total wrong'; end if;
end$$;
select '4.9 smoke checks passed' as status;
rollback;
