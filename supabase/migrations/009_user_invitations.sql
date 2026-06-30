-- 009_user_invitations
-- user_invitations — retained for SCOPE pre-configuration under Cognito (§4.8, §5a).
-- The Supabase Auth invite-email flow is removed; Cognito handles identity. An
-- admin may pre-set scope before a user's first login so they land configured.

create table user_invitations (
  id          uuid primary key default uuidv7(),
  email       text not null,
  invited_by  uuid,                                -- references auth.users
  role_id     uuid references roles (id),
  scope_type  text not null check (scope_type in ('global', 'region', 'property')),
  scope_id    uuid,
  token       text unique not null,                -- secure random token
  accepted_at timestamptz,
  expires_at  timestamptz not null default (now() + interval '7 days'),
  created_at  timestamptz not null default now()
);

create index user_invitations_email_idx on user_invitations (email);

alter table user_invitations enable row level security;
