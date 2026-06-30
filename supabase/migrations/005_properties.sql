-- 005_properties
-- properties (with salesforce_id, ingauge_id, phase_current),
-- property_brand_history, property_owner_history, property_contacts. (§4.4, §11)

create table properties (
  id                uuid primary key default uuidv7(),
  code              text unique not null,
  name              text not null,
  lifecycle_state   text not null default 'onboarding'
                    check (lifecycle_state in ('onboarding', 'activated', 'archived')),
  phase_current     text check (phase_current in ('data', 'configuration', 'provisioning')),
  salesforce_id     text unique,                 -- Salesforce CRM record ID (§4.4, DL-RS-018)
  ingauge_id        text unique,                 -- IN-Gauge platform tenant ID
  region_id         uuid references regions (id),
  brand_id          uuid references brands (id),
  owner_id          uuid references owners (id),
  billing_entity_id uuid,                         -- rare portfolio billing
  room_count        integer,
  country           text,
  city              text,
  timezone          text,
  start_date        date,
  activation_date   date,                         -- user-set milestone
  archived_at       timestamptz,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  -- phase_current is only meaningful while onboarding (DL-RS-020).
  constraint phase_current_only_onboarding
    check (lifecycle_state = 'onboarding' or phase_current is null)
);

create index properties_lifecycle_idx on properties (lifecycle_state);
create index properties_region_idx on properties (region_id);

-- Auto-assign display code on insert if not provided.
create or replace function set_property_code()
returns trigger
language plpgsql
as $$
begin
  if new.code is null or new.code = '' then
    new.code := generate_display_code('PRP');
  end if;
  return new;
end;
$$;

create trigger trg_property_code
  before insert on properties
  for each row execute function set_property_code();

-- Effective-dated brand history — hotels change flags every 4–5 years (§4.4).
create table property_brand_history (
  id             uuid primary key default uuidv7(),
  property_id    uuid not null references properties (id) on delete cascade,
  brand_id       uuid not null references brands (id),
  effective_from date not null,
  effective_to   date,
  created_at     timestamptz not null default now()
);

create table property_owner_history (
  id             uuid primary key default uuidv7(),
  property_id    uuid not null references properties (id) on delete cascade,
  owner_id       uuid not null references owners (id),
  effective_from date not null,
  effective_to   date,
  created_at     timestamptz not null default now()
);

create table property_contacts (
  id          uuid primary key default uuidv7(),
  property_id uuid not null references properties (id) on delete cascade,
  user_id     uuid not null,                       -- references auth.users
  role_type   text not null check (role_type in ('tech_owner', 'csc', 'gm', 'other')),
  active      boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create index property_contacts_property_idx on property_contacts (property_id);

alter table properties             enable row level security;
alter table property_brand_history enable row level security;
alter table property_owner_history enable row level security;
alter table property_contacts      enable row level security;
