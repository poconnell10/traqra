-- 013_event_types_and_triggers
-- Triggers that emit events via dispatch_event() and write system journal
-- entries on key state changes (§7, §12). All event writes go through
-- dispatch_event (Guardrail #5).

-- Small helper: insert a system_event journal entry.
create or replace function _journal_system(p_property_id uuid, p_template text, p_body text)
returns void
language plpgsql
as $$
begin
  insert into journal_entries (property_id, author_id, entry_type, body, system_template)
  values (p_property_id, null, 'system_event', p_body, p_template);
end;
$$;

-- ===========================================================================
-- Property creation: default phase, seed tasks, dispatch + journal (§12).
-- ===========================================================================
create or replace function property_set_initial_phase()
returns trigger
language plpgsql
as $$
begin
  if new.lifecycle_state = 'onboarding' and new.phase_current is null then
    new.phase_current := 'data';
  end if;
  return new;
end;
$$;

create trigger trg_property_initial_phase
  before insert on properties
  for each row execute function property_set_initial_phase();

create or replace function property_after_insert()
returns trigger
language plpgsql
as $$
begin
  perform create_property_tasks(new.id);                 -- 20 task rows (§12)
  perform dispatch_event('property.created',
    jsonb_build_object('property_id', new.id, 'code', new.code, 'name', new.name));
  perform _journal_system(new.id, 'STATUS_CHANGED',
    'Property ' || new.code || ' created and entered the Data phase.');
  return new;
end;
$$;

create trigger trg_property_after_insert
  after insert on properties
  for each row execute function property_after_insert();

-- ===========================================================================
-- Property lifecycle_state changes: status_changed / archived (§7).
-- ===========================================================================
create or replace function property_after_update()
returns trigger
language plpgsql
as $$
begin
  if new.lifecycle_state is distinct from old.lifecycle_state then
    perform dispatch_event('property.status_changed',
      jsonb_build_object('property_id', new.id, 'from', old.lifecycle_state, 'to', new.lifecycle_state));
    perform _journal_system(new.id, 'STATUS_CHANGED',
      'Lifecycle state changed from ' || old.lifecycle_state || ' to ' || new.lifecycle_state || '.');

    if new.lifecycle_state = 'archived' then
      perform dispatch_event('property.archived', jsonb_build_object('property_id', new.id));
      perform _journal_system(new.id, 'ARCHIVED', 'Property archived.');
    end if;
  end if;
  return new;
end;
$$;

create trigger trg_property_after_update
  after update on properties
  for each row execute function property_after_update();

-- Stamp archived_at when state moves to archived.
create or replace function property_stamp_archived()
returns trigger
language plpgsql
as $$
begin
  if new.lifecycle_state = 'archived' and old.lifecycle_state is distinct from 'archived' and new.archived_at is null then
    new.archived_at := now();
    new.phase_current := null;
  end if;
  return new;
end;
$$;

create trigger trg_property_stamp_archived
  before update on properties
  for each row execute function property_stamp_archived();

-- ===========================================================================
-- Task status changes: status_changed / completed / blocked, phase-gate
-- advancement, and integrity validation passed/failed (§7, §12).
-- ===========================================================================
create or replace function task_after_update()
returns trigger
language plpgsql
as $$
declare
  d record;
begin
  if new.status is distinct from old.status then
    select task_key, phase, is_phase_gate into d
    from lifecycle_task_definitions where id = new.task_definition_id;

    perform dispatch_event('task.status_changed',
      jsonb_build_object('property_id', new.property_id, 'task_key', d.task_key,
                         'from', old.status, 'to', new.status));

    -- --- Completed ---
    if new.status = 'complete' then
      perform dispatch_event('task.completed',
        jsonb_build_object('property_id', new.property_id, 'task_key', d.task_key));
      perform _journal_system(new.property_id, 'TASK_COMPLETED',
        'Task "' || d.task_key || '" completed.');

      -- Data gate pass → advance to Configuration (§12).
      if d.task_key = 'data_integrity_validation' then
        perform dispatch_event('integrity_validation.passed',
          jsonb_build_object('property_id', new.property_id));
        perform _journal_system(new.property_id, 'INTEGRITY_VALIDATION_PASSED',
          'Data Integrity Validation signed off.');
        update properties set phase_current = 'configuration'
          where id = new.property_id and phase_current = 'data';
        perform _journal_system(new.property_id, 'PHASE_ADVANCED',
          'Advanced to the Configuration phase.');
      end if;

      -- Configuration gate pass → advance to Provisioning (§12).
      if d.task_key = 'config_training' then
        update properties set phase_current = 'provisioning'
          where id = new.property_id and phase_current = 'configuration';
        perform _journal_system(new.property_id, 'PHASE_ADVANCED',
          'Advanced to the Provisioning phase.');
      end if;
    end if;

    -- --- Blocked ---
    if new.status = 'blocked' then
      perform dispatch_event('task.blocked',
        jsonb_build_object('property_id', new.property_id, 'task_key', d.task_key,
                           'reason', new.blocked_reason));
      perform _journal_system(new.property_id, 'TASK_BLOCKED',
        'Task "' || d.task_key || '" blocked: ' || coalesce(new.blocked_reason, 'no reason given') || '.');
    end if;

    -- --- Integrity validation reopened after prior completion (§7) ---
    if d.task_key = 'data_integrity_validation'
       and old.status = 'complete' and new.status <> 'complete' then
      perform dispatch_event('integrity_validation.failed',
        jsonb_build_object('property_id', new.property_id));
      perform _journal_system(new.property_id, 'INTEGRITY_VALIDATION_FAILED',
        'Data Integrity Validation was reopened after sign-off.');
    end if;
  end if;

  return new;
end;
$$;

create trigger trg_task_after_update
  after update on property_lifecycle_tasks
  for each row execute function task_after_update();
