-- Additive, single migration. Fail on any name collision.
create table public.noyro_items (
    account_id uuid not null references auth.users(id) on delete cascade,
    item_id uuid not null,
    modified double precision not null check (modified > '-Infinity' and modified < 'Infinity'),
    deleted boolean not null,
    payload text collate "C" not null check (length(payload) > 0),
    primary key (account_id, item_id)
);

-- A row grants premium until the given instant. NULL means permanent.
create table public.noyro_premium (
    account_id uuid primary key references auth.users(id) on delete cascade,
    expires_at timestamptz
);

-- No direct client access, even to one's own rows. The RPCs are the only client API.
alter table public.noyro_items enable row level security;
alter table public.noyro_premium enable row level security;
revoke all on public.noyro_items, public.noyro_premium from public, anon, authenticated;
grant select, insert, update, delete on public.noyro_premium to service_role;

-- NULL items requests just the account. [] requests a complete pull.
create function public.noyro_sync(p_account uuid, p_items jsonb default null)
returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
    caller uuid := auth.uid();
    account_email text;
    premium boolean;
    snapshot jsonb;
begin
    if caller is null or caller is distinct from p_account then
        raise sqlstate 'PT401' using message = 'Invalid account';
    end if;

    -- Serialize this account's snapshots and deletion. Check the live session,
    -- since an unexpired JWT can outlive logout or account deletion.
    perform pg_advisory_xact_lock(hashtextextended(caller::text, 70126));
    select u.email into account_email
      from auth.users u join auth.sessions s on s.user_id = u.id
     where u.id = caller and s.id = (auth.jwt()->>'session_id')::uuid
       and (s.not_after is null or s.not_after > now())
       and u.deleted_at is null and (u.banned_until is null or u.banned_until <= now());
    if not found then
        raise sqlstate 'PT401' using message = 'Invalid session';
    end if;

    if p_items is not null then
        insert into public.noyro_items as stored (account_id, item_id, modified, deleted, payload)
        select distinct on (i.id) caller, i.id, i.modified, i.deleted, i.payload
          from jsonb_to_recordset(p_items)
            as i(id uuid, modified double precision, deleted boolean, payload text)
         order by i.id, i.modified desc, i.deleted desc, i.payload collate "C" desc
        on conflict (account_id, item_id) do update
            set modified = excluded.modified, deleted = excluded.deleted, payload = excluded.payload
          where (excluded.modified, excluded.deleted, excluded.payload)
              > (stored.modified, stored.deleted, stored.payload);

        select coalesce(jsonb_agg(jsonb_build_object(
            'id', item_id, 'modified', modified, 'deleted', deleted, 'payload', payload
        ) order by item_id), '[]'::jsonb) into snapshot
        from public.noyro_items where account_id = caller;
    end if;

    select exists (
        select 1 from public.noyro_premium
        where account_id = caller and (expires_at is null or expires_at > now())
    ) into premium;
    return jsonb_build_object('id', caller, 'email', account_email, 'premium', premium, 'items', snapshot);
end;
$$;

create function public.noyro_delete_account(p_account uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
    caller uuid := auth.uid();
begin
    if caller is null or caller is distinct from p_account then
        raise sqlstate 'PT401' using message = 'Invalid account';
    end if;
    perform pg_advisory_xact_lock(hashtextextended(caller::text, 70126));
    delete from auth.users u
     where u.id = caller and u.deleted_at is null
       and (u.banned_until is null or u.banned_until <= now())
       and exists (
           select 1 from auth.sessions s where s.user_id = caller
             and s.id = (auth.jwt()->>'session_id')::uuid
             and (s.not_after is null or s.not_after > now())
       );
    if not found then
        raise sqlstate 'PT401' using message = 'Invalid session';
    end if;
end;
$$;

revoke all on function public.noyro_sync(uuid, jsonb), public.noyro_delete_account(uuid)
    from public, anon, authenticated, service_role;
grant execute on function public.noyro_sync(uuid, jsonb), public.noyro_delete_account(uuid)
    to authenticated;
