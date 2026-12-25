-- Transactional isolation/limit checks. Leaves no users or rows behind.
begin;
insert into auth.users(id,email,raw_user_meta_data) values('10000000-0000-4000-8000-000000000001','feather-test-one@example.invalid','{}'),('10000000-0000-4000-8000-000000000002','feather-test-two@example.invalid','{}');
set local role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000001","role":"authenticated"}',true);
insert into public.accounts(user_id,name) select auth.uid(),'Fixture '||i from generate_series(1,50)i;
do $$begin
 begin
  insert into public.accounts(user_id,name)values(auth.uid(),'Number 51');
  raise exception 'TEST FAILED: 51st account accepted';
 exception when sqlstate 'P0001' then
  if sqlerrm not like 'ACCOUNT_LIMIT_REACHED%'then raise;end if;
 end;
 begin
  update public.profiles set account_limit=1000 where id=auth.uid();
  raise exception 'TEST FAILED: quota edit accepted';
 exception when sqlstate 'P0001' then
  if sqlerrm not like 'Profile identity%'then raise;end if;
 end;
end $$;
insert into public.feather_status(account_id,user_id,hive) select id,auth.uid(),'{"gifted":7}' from public.accounts limit 1;
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000002","role":"authenticated"}',true);
do $$begin
 if exists(select 1 from public.accounts)then raise exception 'TEST FAILED: cross-user accounts visible';end if;
 if exists(select 1 from public.feather_status)then raise exception 'TEST FAILED: cross-user snapshots visible';end if;
 begin
  perform key_hash from public.api_keys;
  raise exception 'TEST FAILED: hash column readable';
 exception when insufficient_privilege then null;
 end;
end $$;
reset role;
select 'PASS: limit 50; protected quota; account/snapshot RLS; private key hashes' as result;
rollback;
