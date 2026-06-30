-- 010_ttv_tables
-- ttv_events (with phase column) + ttv_parameters and v1 parameter seed.
-- (§4.7.1, DL-RS-010/011/012). TTV events are the activation plan — distinct
-- from lifecycle tasks (DL-RS-011).

create table ttv_events (
  id            uuid primary key default uuidv7(),
  property_id   uuid not null references properties (id) on delete cascade,
  category      text not null check (category in (
                  'kickoff_calls', 'products_revenue', 'front_desk_sop',
                  'ingauge_config', 'elearning', 'administrative', 'data',
                  'infrastructure_integration')),
  phase         text not null check (phase in ('data', 'configuration', 'provisioning')),
  priority      integer not null check (priority between 1 and 3),     -- P
  window_days   integer not null check (window_days > 0),              -- W
  t_start       date,                          -- null = NOT_SCHEDULED
  t_due         date,                          -- derived: t_start + window_days
  t_done        date,                          -- set on completion
  t_meet        date,                          -- last/next meeting date
  no_contact    boolean not null default false,
  escalated     boolean not null default false,
  dependency_id uuid references ttv_events (id),
  d_bank        numeric not null default 0,    -- banked delay; only field the engine writes
  last_notice   text,                          -- last notification level (de-dup)
  notes         text,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  -- Edge-case guard (§4.7.9): t_done must not precede t_start.
  constraint ttv_done_after_start check (t_done is null or t_start is null or t_done >= t_start)
);

create index ttv_events_property_idx on ttv_events (property_id);
create index ttv_events_phase_idx on ttv_events (property_id, phase);

-- Derive t_due from t_start + window_days on write.
create or replace function ttv_set_due()
returns trigger
language plpgsql
as $$
begin
  if new.t_start is not null then
    new.t_due := new.t_start + new.window_days;   -- date + integer days = date
  else
    new.t_due := null;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

create trigger trg_ttv_set_due
  before insert or update on ttv_events
  for each row execute function ttv_set_due();

-- ttv_parameters — all model behaviour is tunable, never hard-coded (§4.7.1).
create table ttv_parameters (
  key         text primary key,
  value       numeric not null,
  description text,
  updated_at  timestamptz not null default now()
);

insert into ttv_parameters (key, value, description) values
  ('b_max',   1.20, 'Pace bonus cap'),
  ('b',       0.20, 'Early bonus rate'),
  ('k',       0.50, 'Late decay rate'),
  ('m_floor', 0.20, 'Late credit floor'),
  ('g',       0.20, 'Grace fraction before overdue'),
  ('s',       0.70, 'Overdue steepness'),
  ('e',       1.30, 'Overdue exponent (convexity)'),
  ('n_cap',  -0.20, 'Not-started/stalling cap'),
  ('a_appr',  0.30, 'Notification approach band'),
  ('a_final', 0.10, 'Notification final band'),
  ('t_blk',  -0.50, 'Blocker alert threshold'),
  ('t_esc',  -1.00, 'Senior escalation threshold');

alter table ttv_events     enable row level security;
alter table ttv_parameters enable row level security;
