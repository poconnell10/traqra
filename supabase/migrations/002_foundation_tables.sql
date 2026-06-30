-- 002_foundation_tables
-- roles, permissions, role_permissions, user_role_assignments, id_sequences,
-- event_outbox, column_classifications. (§4.2, §11)
-- All tables have RLS enabled (§4.1). Policies are defined in 012.

-- id_sequences must exist before generate_display_code() is ever called.
create table id_sequences (
  prefix    text primary key,
  next_val  bigint not null default 1
);

create table roles (
  id          uuid primary key default uuidv7(),
  name        text unique not null,
  description text,
  created_at  timestamptz not null default now()
);

create table permissions (
  id          uuid primary key default uuidv7(),
  key         text unique not null,
  description text,
  created_at  timestamptz not null default now()
);

create table role_permissions (
  role_id       uuid not null references roles (id) on delete cascade,
  permission_id uuid not null references permissions (id) on delete cascade,
  primary key (role_id, permission_id)
);

create table user_role_assignments (
  id          uuid primary key default uuidv7(),
  user_id     uuid not null,                       -- references auth.users
  role_id     uuid not null references roles (id),
  scope_type  text not null check (scope_type in ('global', 'region', 'property')),
  scope_id    uuid,                                -- null for global
  deleted_at  timestamptz,                         -- set on deactivate (§9.5)
  created_at  timestamptz not null default now(),
  unique (user_id, role_id, scope_type, scope_id)
);

create index user_role_assignments_user_idx on user_role_assignments (user_id);

create table event_outbox (
  id           uuid primary key default uuidv7(),
  event_type   text not null,
  payload      jsonb not null,
  processed_at timestamptz,
  created_at   timestamptz not null default now()
);

create index event_outbox_unprocessed_idx on event_outbox (created_at) where processed_at is null;

create table column_classifications (
  table_name  text not null,
  column_name text not null,
  sensitivity text not null check (sensitivity in ('public', 'internal', 'confidential', 'restricted')),
  primary key (table_name, column_name)
);

-- RLS on (Guardrail #4 / §4.1). Policies arrive in 012.
alter table roles                  enable row level security;
alter table permissions            enable row level security;
alter table role_permissions       enable row level security;
alter table user_role_assignments  enable row level security;
alter table id_sequences           enable row level security;
alter table event_outbox           enable row level security;
alter table column_classifications enable row level security;
