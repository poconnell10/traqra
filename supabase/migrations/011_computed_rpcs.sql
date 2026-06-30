-- 011_computed_rpcs
-- TTV scoring engine RPCs + create_property_tasks + unresolved_blocker_counts.
-- Implements the full algorithm (§4.7): state machine, time multiplier M,
-- banked-delay application, and priority-weighted roll-up. (DL-RS-008/010)
--
-- d_bank is persisted by the daily scorer edge function (§4.7.8). These read-side
-- RPCs treat d_bank as given and compute live M / state fresh on every call
-- (state is never stored — §4.7.2).

-- ===========================================================================
-- _ttv_compute(property_id) — per-event detail rows. Single source of the
-- state machine (§4.7.2) and time multiplier (§4.7.3); everything else rolls up
-- from here.
-- ===========================================================================
create or replace function _ttv_compute(p_property_id uuid)
returns table (
  event_id        uuid,
  category        text,
  phase           text,
  priority        integer,
  state           text,
  m               numeric,
  event_score     numeric,
  event_score_max numeric
)
language plpgsql
stable
as $$
declare
  rec record;
  params jsonb;
  v_bmax numeric; v_b numeric; v_k numeric; v_mfloor numeric;
  v_g numeric; v_s numeric; v_e numeric; v_ncap numeric;
  st text;
  mm numeric;
  l numeric;     -- L = t_done - t_start
  delta numeric; -- t_now - t_start
  unused numeric;
  lateness numeric;
  overrun numeric;
  progress numeric;
  dep_done boolean;
begin
  select jsonb_object_agg(key, value) into params from ttv_parameters;
  v_bmax   := (params->>'b_max')::numeric;
  v_b      := (params->>'b')::numeric;
  v_k      := (params->>'k')::numeric;
  v_mfloor := (params->>'m_floor')::numeric;
  v_g      := (params->>'g')::numeric;
  v_s      := (params->>'s')::numeric;
  v_e      := (params->>'e')::numeric;
  v_ncap   := (params->>'n_cap')::numeric;

  for rec in
    select * from ttv_events where property_id = p_property_id
  loop
    -- --- Resolve state (strict precedence, first match wins; §4.7.2) ---
    if rec.t_start is null or rec.t_start > current_date then
      -- NOT_SCHEDULED (incl. future t_start edge guard, §4.7.9)
      st := 'NOT_SCHEDULED';
    else
      dep_done := true;
      if rec.dependency_id is not null then
        select (t_done is not null) into dep_done from ttv_events where id = rec.dependency_id;
        dep_done := coalesce(dep_done, false);
      end if;

      if rec.dependency_id is not null and not dep_done then
        st := 'BLOCKED';                                  -- outranks OVERDUE
      elsif rec.no_contact or rec.escalated then
        st := 'ESCALATED';                                -- outranks OVERDUE
      elsif rec.t_done is not null then
        l := rec.t_done - rec.t_start;
        if l <= rec.window_days then st := 'COMPLETE_ON_TIME';
        else st := 'COMPLETE_LATE'; end if;
      else
        delta := current_date - rec.t_start;
        if delta > rec.window_days * (1 + v_g) then
          st := 'OVERDUE';
        elsif rec.t_meet is not null then
          st := 'IN_PROGRESS';
        else
          st := 'IN_PROGRESS_NO_MEETING';
        end if;
      end if;
    end if;

    -- --- Time multiplier M (§4.7.3) ---
    if st = 'COMPLETE_ON_TIME' then
      l := rec.t_done - rec.t_start;
      unused := (rec.window_days - l) / rec.window_days::numeric;
      mm := least(v_bmax, 1 + v_b * unused);
    elsif st = 'COMPLETE_LATE' then
      l := rec.t_done - rec.t_start;
      lateness := (l - rec.window_days) / rec.window_days::numeric;
      mm := greatest(v_mfloor, 1 - v_k * lateness);
    elsif st = 'OVERDUE' then
      delta := current_date - rec.t_start;
      overrun := (delta - rec.window_days) / rec.window_days::numeric;
      mm := -(power(overrun, v_e)) * v_s;
    elsif st = 'IN_PROGRESS_NO_MEETING' then
      delta := current_date - rec.t_start;
      progress := least(1, delta / rec.window_days::numeric);
      mm := v_ncap * progress;
    else
      mm := 0;   -- IN_PROGRESS, ESCALATED, BLOCKED, NOT_SCHEDULED
    end if;

    -- --- Event score (§4.7.5). Completed events floor at 0 after d_bank (v1). ---
    event_id := rec.id;
    category := rec.category;
    phase := rec.phase;
    priority := rec.priority;
    state := st;
    m := mm;
    event_score_max := rec.priority * v_bmax;     -- fixed denominator, every event
    if st in ('COMPLETE_ON_TIME', 'COMPLETE_LATE') then
      event_score := rec.priority * greatest(0, mm - rec.d_bank);
    else
      event_score := rec.priority * mm;
    end if;

    return next;
  end loop;
end;
$$;

-- ===========================================================================
-- Roll-up helper (§4.7.6). Empty scope → null (caller displays 'N/A', §4.7.9).
-- ===========================================================================
create or replace function _ttv_rollup(p_property_id uuid, p_phase text default null, p_category text default null)
returns numeric
language sql
stable
as $$
  select case
           when coalesce(sum(event_score_max), 0) = 0 then null
           else round(sum(event_score) / sum(event_score_max) * 100, 1)
         end
  from _ttv_compute(p_property_id)
  where (p_phase is null or phase = p_phase)
    and (p_category is null or category = p_category);
$$;

-- --- Four phase-scoped TTV scores (Guardrail #11, DL-RS-017) ---
create or replace function get_ttv_overall(property_id uuid)
returns numeric language sql stable security invoker as $$
  select _ttv_rollup(property_id, null, null);
$$;

create or replace function get_ttv_data(property_id uuid)
returns numeric language sql stable security invoker as $$
  select _ttv_rollup(property_id, 'data', null);
$$;

create or replace function get_ttv_configuration(property_id uuid)
returns numeric language sql stable security invoker as $$
  select _ttv_rollup(property_id, 'configuration', null);
$$;

create or replace function get_ttv_provisioning(property_id uuid)
returns numeric language sql stable security invoker as $$
  select _ttv_rollup(property_id, 'provisioning', null);
$$;

-- --- Per-category scores with phase label (§4.7.10) ---
create or replace function get_ttv_by_category(property_id uuid)
returns jsonb language sql stable security invoker as $$
  select coalesce(
    jsonb_object_agg(category, jsonb_build_object('phase', phase, 'score', score)),
    '{}'::jsonb)
  from (
    select category, phase,
           case when sum(event_score_max) = 0 then null
                else round(sum(event_score) / sum(event_score_max) * 100, 1) end as score
    from _ttv_compute(property_id)
    group by category, phase
  ) s;
$$;

-- --- All events with state, M, score, phase, category (§4.7.10) ---
create or replace function get_ttv_events(property_id uuid)
returns jsonb language sql stable security invoker as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'event_id', event_id,
    'category', category,
    'phase', phase,
    'priority', priority,
    'state', state,
    'm', m,
    'event_score', event_score,
    'event_score_max', event_score_max)), '[]'::jsonb)
  from _ttv_compute(property_id);
$$;

-- --- Risk derived from TTV + escalation flags (§4.7.10) ---
create or replace function get_risk_from_ttv(property_id uuid)
returns text
language plpgsql
stable
security invoker
as $$
declare
  overall numeric;
  v_tesc numeric;
  v_tblk numeric;
  has_severe boolean;
  has_blocker boolean;
  has_watch boolean;
begin
  select value into v_tesc from ttv_parameters where key = 't_esc';
  select value into v_tblk from ttv_parameters where key = 't_blk';
  overall := _ttv_rollup(property_id, null, null);

  select bool_or(m <= v_tesc), bool_or(m <= v_tblk), bool_or(m < -0.10)
    into has_severe, has_blocker, has_watch
  from _ttv_compute(property_id);

  if coalesce(has_severe, false) or (overall is not null and overall < 0) then
    return 'critical';
  elsif coalesce(has_blocker, false) or (overall is not null and overall < 50) then
    return 'high';
  elsif coalesce(has_watch, false) or (overall is not null and overall < 85) then
    return 'medium';
  else
    return 'low';
  end if;
end;
$$;

-- ===========================================================================
-- unresolved_blocker_counts(property_id) — count of blocked tasks per phase (§6).
-- ===========================================================================
create or replace function unresolved_blocker_counts(property_id uuid)
returns jsonb
language sql
stable
security invoker
as $$
  select coalesce(jsonb_object_agg(phase, cnt), '{}'::jsonb)
  from (
    select d.phase, count(*) as cnt
    from property_lifecycle_tasks plt
    join lifecycle_task_definitions d on d.id = plt.task_definition_id
    where plt.property_id = unresolved_blocker_counts.property_id
      and plt.status = 'blocked'
    group by d.phase
  ) s;
$$;

-- ===========================================================================
-- create_property_tasks(property_id) — seeds the 20 task rows (§6, §12).
-- SECURITY DEFINER: runs regardless of the caller's table-level grants, but is
-- only reachable from the property-creation path.
-- ===========================================================================
create or replace function create_property_tasks(p_property_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into property_lifecycle_tasks (property_id, task_definition_id, status)
  select p_property_id, d.id, 'not_started'
  from lifecycle_task_definitions d
  on conflict (property_id, task_definition_id) do nothing;
end;
$$;

grant execute on function get_ttv_overall(uuid)        to authenticated;
grant execute on function get_ttv_data(uuid)           to authenticated;
grant execute on function get_ttv_configuration(uuid)  to authenticated;
grant execute on function get_ttv_provisioning(uuid)   to authenticated;
grant execute on function get_ttv_by_category(uuid)    to authenticated;
grant execute on function get_ttv_events(uuid)         to authenticated;
grant execute on function get_risk_from_ttv(uuid)      to authenticated;
grant execute on function unresolved_blocker_counts(uuid) to authenticated;
grant execute on function create_property_tasks(uuid)  to authenticated;
