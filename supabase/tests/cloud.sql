-- Only for an empty, disposable PostgreSQL 17 database with psql, never hosted.
\set ON_ERROR_STOP on
begin;
create role anon;
create role authenticated;
create role service_role bypassrls;
create schema auth;
create table auth.users(id uuid primary key, email text, deleted_at timestamptz, banned_until timestamptz);
create table auth.sessions(id uuid primary key, user_id uuid references auth.users on delete cascade, not_after timestamptz);
create function auth.uid() returns uuid language sql as $$select current_setting('mock.uid')::uuid$$;
create function auth.jwt() returns jsonb language sql as $$select jsonb_build_object('session_id', current_setting('mock.sid'))$$;
\i supabase/migrations/20261212145000_noyro_cloud.sql
insert into auth.users(id,email) values
 ('00000000-0000-0000-0000-000000000001','a@example.invalid'),
 ('00000000-0000-0000-0000-000000000002','b@example.invalid');
insert into auth.sessions(id,user_id) select id,id from auth.users;
insert into public.noyro_premium values ('00000000-0000-0000-0000-000000000001',null),
 ('00000000-0000-0000-0000-000000000002',now()-interval '1 second');
do $$
begin
    assert not has_function_privilege('anon','public.noyro_sync(uuid,jsonb)','execute');
    assert not has_function_privilege('anon','public.noyro_delete_account(uuid)','execute');
    assert not has_table_privilege('authenticated','public.noyro_premium','insert,update,delete,select');
    assert not has_table_privilege('authenticated','public.noyro_items','insert,update,delete,select');
    assert (select bool_and(relrowsecurity) from pg_class where oid in ('public.noyro_items'::regclass,'public.noyro_premium'::regclass));
end $$;
set local role authenticated;
do $$
declare
    a uuid := '00000000-0000-0000-0000-000000000001';
    b uuid := '00000000-0000-0000-0000-000000000002';
    first_item jsonb := jsonb_build_object('id',a,'modified',1,'deleted',false,'payload','YQ==');
    newer jsonb := first_item || '{"modified":2,"payload":"Yg=="}';
    tomb jsonb := first_item || '{"modified":2,"deleted":true}';
begin
    perform set_config('mock.uid',a::text,true),set_config('mock.sid',a::text,true);
    assert (public.noyro_sync(a)->>'premium')::boolean;
    assert public.noyro_sync(a,jsonb_build_array(newer,first_item))#>'{items,0}' = newer;
    assert public.noyro_sync(a,jsonb_build_array(tomb))#>'{items,0}' = tomb;
    assert public.noyro_sync(a,jsonb_build_array(first_item,newer))->'items' = jsonb_build_array(tomb);
    begin
        perform public.noyro_sync(b,'[]');
        raise exception 'cross-account sync allowed';
    exception when sqlstate 'PT401' then null;
    end;
    begin
        perform public.noyro_delete_account(b);
        raise exception 'cross-account deletion allowed';
    exception when sqlstate 'PT401' then null;
    end;
    perform set_config('mock.uid',b::text,true);
    begin
        perform public.noyro_delete_account(b);
        raise exception 'foreign session accepted';
    exception when sqlstate 'PT401' then null;
    end;
    perform set_config('mock.sid',b::text,true);
    assert not (public.noyro_sync(b)->>'premium')::boolean;
    assert public.noyro_sync(b,'[]')->'items' = '[]'::jsonb;
    assert public.noyro_sync(b,jsonb_build_array(first_item))->'items' = jsonb_build_array(first_item);
    perform set_config('mock.uid',a::text,true),set_config('mock.sid',a::text,true);
    perform public.noyro_delete_account(a);
    begin
        perform public.noyro_sync(a,'[]');
        raise exception 'stale session accepted';
    exception when sqlstate 'PT401' then null;
    end;
end $$;
reset role;
do $$
begin
    assert (select count(*)=1 from auth.users);
    assert (select count(*)=1 from auth.sessions);
    assert (select count(*)=1 from public.noyro_premium);
    assert (select count(*)=1 and bool_and(not deleted) from public.noyro_items);
end $$;
rollback;
