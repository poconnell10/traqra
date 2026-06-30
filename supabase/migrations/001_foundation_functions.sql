-- 001_foundation_functions
-- Foundation functions: uuidv7, generate_display_code, has_permission,
-- get_user_role, dispatch_event. (§6, §11)
--
-- These are plpgsql/sql functions; bodies referencing foundation tables are
-- resolved at call time, so defining them before 002 is safe.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- uuidv7() — time-ordered UUIDv7 (Stack §2). Layout per RFC 9562:
--   48-bit unix_ts_ms | version 7 | rand | variant 10 | rand
-- ---------------------------------------------------------------------------
create or replace function uuidv7()
returns uuid
language plpgsql
volatile
as $$
declare
  unix_ts_ms bytea;
  uuid_bytes bytea;
begin
  unix_ts_ms := substring(int8send((extract(epoch from clock_timestamp()) * 1000)::bigint) from 3);
  uuid_bytes := uuid_send(gen_random_uuid());
  -- first 6 bytes = millisecond timestamp
  uuid_bytes := overlay(uuid_bytes placing unix_ts_ms from 1 for 6);
  -- byte 6: set version nibble to 7 (0111), keep low nibble random
  uuid_bytes := set_byte(uuid_bytes, 6, (get_byte(uuid_bytes, 6) & 15) | 112);
  -- byte 8: set variant bits to 10xx
  uuid_bytes := set_byte(uuid_bytes, 8, (get_byte(uuid_bytes, 8) & 63) | 128);
  return encode(uuid_bytes, 'hex')::uuid;
end;
$$;

-- ---------------------------------------------------------------------------
-- generate_display_code(prefix) — atomic, prefix-based display code (§4.1, §6).
-- Produces e.g. 'PRP-0001'. Atomicity comes from the upsert on id_sequences.
-- ---------------------------------------------------------------------------
create or replace function generate_display_code(p_prefix text)
returns text
language plpgsql
as $$
declare
  n bigint;
begin
  insert into id_sequences (prefix, next_val)
  values (p_prefix, 2)
  on conflict (prefix) do update set next_val = id_sequences.next_val + 1
  returning next_val - 1 into n;

  return p_prefix || '-' || lpad(n::text, 4, '0');
end;
$$;

-- ---------------------------------------------------------------------------
-- has_permission(user_id, permission_key, property_id) — RLS helper (§6).
-- Honours scope: global > region (of the property) > exact property.
-- ---------------------------------------------------------------------------
create or replace function has_permission(user_id uuid, permission_key text, property_id uuid default null)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  return exists (
    select 1
    from user_role_assignments ura
    join role_permissions rp on rp.role_id = ura.role_id
    join permissions p on p.id = rp.permission_id
    where ura.user_id = has_permission.user_id
      and p.key = has_permission.permission_key
      and (
        ura.scope_type = 'global'
        or (ura.scope_type = 'property' and ura.scope_id = has_permission.property_id)
        or (
          ura.scope_type = 'region'
          and has_permission.property_id is not null
          and ura.scope_id = (select region_id from properties where id = has_permission.property_id)
        )
      )
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- get_user_role(user_id) — returns the most privileged role name (§6, DL-RS-006).
-- Used in 15+ RLS policies; keep granted to `authenticated`.
-- ---------------------------------------------------------------------------
create or replace function get_user_role(user_id uuid)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  role_name text;
begin
  select r.name into role_name
  from user_role_assignments ura
  join roles r on r.id = ura.role_id
  where ura.user_id = get_user_role.user_id
  order by case r.name
    when 'admin' then 1
    when 'manager' then 2
    when 'engineer' then 3
    when 'operations' then 4
    when 'viewer' then 5
    else 99
  end
  limit 1;

  return role_name;
end;
$$;

-- ---------------------------------------------------------------------------
-- dispatch_event(event_type, payload) — SOLE write path to event_outbox (§7,
-- Guardrail #5). SECURITY DEFINER. Nothing else may insert into event_outbox.
-- ---------------------------------------------------------------------------
create or replace function dispatch_event(event_type text, payload jsonb)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  new_id uuid;
begin
  insert into event_outbox (id, event_type, payload, created_at)
  values (uuidv7(), dispatch_event.event_type, dispatch_event.payload, now())
  returning id into new_id;

  return new_id;
end;
$$;

-- Grants: these functions are called by RLS policies / authenticated sessions.
grant execute on function has_permission(uuid, text, uuid) to authenticated;
grant execute on function get_user_role(uuid) to authenticated;
grant execute on function dispatch_event(text, jsonb) to authenticated;
grant execute on function generate_display_code(text) to authenticated;
