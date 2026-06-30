-- 006_lifecycle_tasks
-- lifecycle_task_definitions, property_lifecycle_tasks, and the THREE gate
-- triggers that enforce phase sequencing at the database level (§4.5, DL-RS-005).

create table lifecycle_task_definitions (
  id              uuid primary key default uuidv7(),
  task_key        text unique not null,
  phase           text not null check (phase in ('data', 'configuration', 'provisioning')),
  display_name    text not null,
  description     text,
  required_role   text not null,                   -- minimum role to complete
  is_phase_gate   boolean not null default false,  -- true = blocks next phase start
  completion_mode text not null
                  check (completion_mode in ('manual_signoff', 'auto', 'auto_with_override')),
  order_index     integer not null,
  timeframe_days  integer,                          -- expected window for TTV scoring
  created_at      timestamptz not null default now()
);

create table property_lifecycle_tasks (
  id                 uuid primary key default uuidv7(),
  property_id        uuid not null references properties (id) on delete cascade,
  task_definition_id uuid not null references lifecycle_task_definitions (id),
  status             text not null default 'not_started'
                     check (status in ('not_started', 'in_progress', 'complete', 'blocked')),
  assigned_to        uuid,
  completed_by       uuid,
  completed_at       timestamptz,
  due_date           date,                          -- start_date + timeframe_days at task start
  blocked_reason     text,
  notes              text,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  unique (property_id, task_definition_id)
);

create index plt_property_idx on property_lifecycle_tasks (property_id);
create index plt_status_idx on property_lifecycle_tasks (status);

-- ===========================================================================
-- GATE 1 — Configuration locked until Data Integrity Validation passes
-- (Guardrail #8). Rejects any UPDATE moving a configuration task to in_progress
-- while data_integrity_validation is not complete for the same property.
-- ===========================================================================
create or replace function gate_configuration_locked()
returns trigger
language plpgsql
as $$
declare
  task_phase text;
begin
  if new.status <> 'in_progress' then
    return new;
  end if;

  select phase into task_phase
  from lifecycle_task_definitions
  where id = new.task_definition_id;

  if task_phase = 'configuration' then
    if not exists (
      select 1
      from property_lifecycle_tasks plt
      join lifecycle_task_definitions d on d.id = plt.task_definition_id
      where plt.property_id = new.property_id
        and d.task_key = 'data_integrity_validation'
        and plt.status = 'complete'
    ) then
      raise exception 'Configuration phase is locked until Data Integrity Validation is complete.';
    end if;
  end if;

  return new;
end;
$$;

create trigger trg_gate_configuration
  before update on property_lifecycle_tasks
  for each row execute function gate_configuration_locked();

-- ===========================================================================
-- GATE 2 — Provisioning locked until ALL Configuration tasks complete
-- (Guardrail #9).
-- ===========================================================================
create or replace function gate_provisioning_locked()
returns trigger
language plpgsql
as $$
declare
  task_phase text;
begin
  if new.status <> 'in_progress' then
    return new;
  end if;

  select phase into task_phase
  from lifecycle_task_definitions
  where id = new.task_definition_id;

  if task_phase = 'provisioning' then
    if exists (
      select 1
      from property_lifecycle_tasks plt
      join lifecycle_task_definitions d on d.id = plt.task_definition_id
      where plt.property_id = new.property_id
        and d.phase = 'configuration'
        and plt.status <> 'complete'
    ) then
      raise exception 'Provisioning phase is locked until all Configuration tasks are complete.';
    end if;
  end if;

  return new;
end;
$$;

create trigger trg_gate_provisioning
  before update on property_lifecycle_tasks
  for each row execute function gate_provisioning_locked();

-- ===========================================================================
-- GATE 3 — Activation locked until Provisioning readiness sign-off + both
-- external IDs present (Guardrails #10, #3 / DL-RS-018). Fires on properties.
-- ===========================================================================
create or replace function gate_activation_locked()
returns trigger
language plpgsql
as $$
begin
  if new.lifecycle_state = 'activated' and old.lifecycle_state is distinct from 'activated' then
    if not exists (
      select 1
      from property_lifecycle_tasks plt
      join lifecycle_task_definitions d on d.id = plt.task_definition_id
      where plt.property_id = new.id
        and d.task_key = 'prov_activation_readiness'
        and plt.status = 'complete'
    )
      or new.salesforce_id is null
      or new.ingauge_id is null
    then
      raise exception 'Activation requires Provisioning sign-off and both Salesforce ID and IN-Gauge ID to be set.';
    end if;

    -- On activation, clear phase and stamp activation_date if unset (§12).
    new.phase_current := null;
    if new.activation_date is null then
      new.activation_date := current_date;
    end if;
  end if;

  return new;
end;
$$;

create trigger trg_gate_activation
  before update on properties
  for each row execute function gate_activation_locked();

-- ---------------------------------------------------------------------------
-- Task housekeeping: derive due_date at task start; stamp completion time.
-- ---------------------------------------------------------------------------
create or replace function task_lifecycle_housekeeping()
returns trigger
language plpgsql
as $$
declare
  tf integer;
  prop_start date;
begin
  -- Derive due_date when a task first moves to in_progress.
  if new.status = 'in_progress' and old.status is distinct from 'in_progress' and new.due_date is null then
    select d.timeframe_days into tf
    from lifecycle_task_definitions d
    where d.id = new.task_definition_id;

    select p.start_date into prop_start from properties p where p.id = new.property_id;

    if tf is not null and prop_start is not null then
      new.due_date := prop_start + tf;   -- date + integer days = date
    end if;
  end if;

  -- Stamp completion metadata.
  if new.status = 'complete' and old.status is distinct from 'complete' and new.completed_at is null then
    new.completed_at := now();
  end if;

  new.updated_at := now();
  return new;
end;
$$;

create trigger trg_task_housekeeping
  before update on property_lifecycle_tasks
  for each row execute function task_lifecycle_housekeeping();

alter table lifecycle_task_definitions enable row level security;
alter table property_lifecycle_tasks   enable row level security;
