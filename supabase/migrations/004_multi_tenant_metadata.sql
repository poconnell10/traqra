-- 004_multi_tenant_metadata
-- brands, owners, regions — metadata on properties, never first-class
-- operational entities (Guardrail #1). (§4.3, §11)

create table brands (
  id         uuid primary key default uuidv7(),
  code       text unique,
  name       text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table owners (
  id         uuid primary key default uuidv7(),
  code       text unique,
  name       text not null,
  owner_type text check (owner_type in ('reit', 'pe_fund', 'independent', 'other')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table regions (
  id         uuid primary key default uuidv7(),
  code       text unique,
  name       text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table brands  enable row level security;
alter table owners  enable row level security;
alter table regions enable row level security;
