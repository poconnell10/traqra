-- 008_journal
-- journal_entries, journal_entry_reactions, journal_entry_attachments. (§4.6, §11)

create table journal_entries (
  id               uuid primary key default uuidv7(),
  code             text unique,
  property_id      uuid not null references properties (id) on delete cascade,
  author_id        uuid,                            -- references auth.users; null for system
  parent_id        uuid references journal_entries (id),  -- threading; max depth 1 (enforced below)
  entry_type       text not null check (entry_type in ('user_note', 'system_event')),
  body             text not null,
  customer_visible boolean not null default false,
  system_template  text,                            -- e.g. 'PHASE_ADVANCED', 'TASK_COMPLETED'
  deleted_at       timestamptz,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

create index journal_property_idx on journal_entries (property_id, created_at desc);
create index journal_parent_idx on journal_entries (parent_id);

-- Threading is single-level only (§9.4): a reply may not itself be replied to.
create or replace function enforce_journal_depth()
returns trigger
language plpgsql
as $$
begin
  if new.parent_id is not null then
    if exists (select 1 from journal_entries where id = new.parent_id and parent_id is not null) then
      raise exception 'Journal threading is limited to a single level (max depth 1).';
    end if;
  end if;
  return new;
end;
$$;

create trigger trg_journal_depth
  before insert or update on journal_entries
  for each row execute function enforce_journal_depth();

-- Assign a display code (RJ-####) on insert if absent.
create or replace function set_journal_code()
returns trigger
language plpgsql
as $$
begin
  if new.code is null or new.code = '' then
    new.code := generate_display_code('RJ');
  end if;
  return new;
end;
$$;

create trigger trg_journal_code
  before insert on journal_entries
  for each row execute function set_journal_code();

create table journal_entry_reactions (
  id         uuid primary key default uuidv7(),
  entry_id   uuid not null references journal_entries (id) on delete cascade,
  user_id    uuid not null,
  emoji      text not null,
  created_at timestamptz not null default now(),
  unique (entry_id, user_id, emoji)
);

create table journal_entry_attachments (
  id         uuid primary key default uuidv7(),
  entry_id   uuid not null references journal_entries (id) on delete cascade,
  file_name  text not null,
  file_url   text not null,
  file_size  integer,
  created_at timestamptz not null default now()
);

alter table journal_entries            enable row level security;
alter table journal_entry_reactions    enable row level security;
alter table journal_entry_attachments  enable row level security;
