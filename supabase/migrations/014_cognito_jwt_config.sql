-- 014_cognito_jwt_config
-- Cognito → Revploy role sync (§5a, DL-RS-009). Supabase is configured to accept
-- the Cognito-issued JWT (JWKS endpoint set in project config / dashboard — not
-- expressible as SQL). This migration provides the SERVER-SIDE sync function that
-- maps the `cognito:groups` claim to a role assignment on each login.
--
-- Cognito group is the source of truth for ROLE; user_role_assignments is the
-- runtime cache (§5a step 4). SCOPE remains admin-managed within Revploy.

-- Maps a Cognito group name to a Revploy role name.
create or replace function cognito_group_to_role(group_name text)
returns text
language sql
immutable
as $$
  select case group_name
    when 'revploy-admins'     then 'admin'
    when 'revploy-managers'   then 'manager'
    when 'revploy-engineers'  then 'engineer'
    when 'revploy-operations' then 'operations'
    when 'revploy-viewers'    then 'viewer'
    else null
  end;
$$;

-- ===========================================================================
-- sync_role_from_cognito(user_id, groups) — upsert a global role assignment
-- from the user's Cognito groups. Called by the post-auth hook / Lambda on first
-- and subsequent logins (§5a steps 3–5). Honours any scope pre-set via an
-- accepted user_invitations row.
-- ===========================================================================
create or replace function sync_role_from_cognito(p_user_id uuid, p_groups text[])
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  grp text;
  role_name text;
  role_uuid uuid;
  inv record;
begin
  foreach grp in array coalesce(p_groups, '{}') loop
    role_name := cognito_group_to_role(grp);
    if role_name is null then
      continue;
    end if;

    select id into role_uuid from roles where name = role_name;
    if role_uuid is null then
      continue;
    end if;

    -- If an admin pre-configured scope via an open invitation for this role, use it.
    select * into inv
    from user_invitations
    where role_id = role_uuid and accepted_at is null and expires_at > now()
    order by created_at desc
    limit 1;

    if found then
      insert into user_role_assignments (user_id, role_id, scope_type, scope_id)
      values (p_user_id, role_uuid, inv.scope_type, inv.scope_id)
      on conflict (user_id, role_id, scope_type, scope_id) do nothing;

      update user_invitations set accepted_at = now() where id = inv.id;
      perform dispatch_event('user.joined', jsonb_build_object('user_id', p_user_id));
    else
      -- Default to global scope; an admin can refine scope later in User Management.
      insert into user_role_assignments (user_id, role_id, scope_type, scope_id)
      values (p_user_id, role_uuid, 'global', null)
      on conflict (user_id, role_id, scope_type, scope_id) do nothing;
    end if;
  end loop;
end;
$$;

grant execute on function sync_role_from_cognito(uuid, text[]) to authenticated;
