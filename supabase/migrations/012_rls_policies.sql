-- 012_rls_policies
-- RLS policies for every table (Guardrails #2, #4 — no feature ships without RLS).
-- Policies lean on has_permission() / get_user_role() (§6). auth.uid() is the
-- Cognito-authenticated user id validated by Supabase (§5a).
--
-- Notes on write paths:
--  * event_outbox has NO insert policy — dispatch_event() (SECURITY DEFINER, owned
--    by the table owner) is the sole writer (Guardrail #5); client inserts are denied.
--  * property_lifecycle_tasks has no client insert policy — rows are seeded by
--    create_property_tasks() (SECURITY DEFINER).
--  * ttv_events.d_bank is written by the daily scorer using the service role.

-- ---------- Foundation reference tables: read-all, admin-write ----------
create policy roles_read on roles for select to authenticated using (true);
create policy roles_admin on roles for all to authenticated
  using (get_user_role(auth.uid()) = 'admin') with check (get_user_role(auth.uid()) = 'admin');

create policy permissions_read on permissions for select to authenticated using (true);
create policy permissions_admin on permissions for all to authenticated
  using (get_user_role(auth.uid()) = 'admin') with check (get_user_role(auth.uid()) = 'admin');

create policy role_permissions_read on role_permissions for select to authenticated using (true);
create policy role_permissions_admin on role_permissions for all to authenticated
  using (get_user_role(auth.uid()) = 'admin') with check (get_user_role(auth.uid()) = 'admin');

create policy column_classifications_read on column_classifications for select to authenticated using (true);
create policy column_classifications_admin on column_classifications for all to authenticated
  using (get_user_role(auth.uid()) = 'admin') with check (get_user_role(auth.uid()) = 'admin');

-- ---------- user_role_assignments: self-read or user:read; admin-write ----------
create policy ura_read on user_role_assignments for select to authenticated
  using (user_id = auth.uid() or has_permission(auth.uid(), 'user:read', null));
create policy ura_write on user_role_assignments for all to authenticated
  using (has_permission(auth.uid(), 'user:invite', null))
  with check (has_permission(auth.uid(), 'user:invite', null));

-- ---------- event_outbox: read for anyone who can read users/logs; no insert ----------
create policy event_outbox_read on event_outbox for select to authenticated
  using (get_user_role(auth.uid()) is not null);

-- ---------- Metadata: read-all, *:manage to write ----------
create policy brands_read on brands for select to authenticated using (true);
create policy brands_manage on brands for all to authenticated
  using (has_permission(auth.uid(), 'brand:manage', null))
  with check (has_permission(auth.uid(), 'brand:manage', null));

create policy owners_read on owners for select to authenticated using (true);
create policy owners_manage on owners for all to authenticated
  using (has_permission(auth.uid(), 'owner:manage', null))
  with check (has_permission(auth.uid(), 'owner:manage', null));

create policy regions_read on regions for select to authenticated using (true);
create policy regions_manage on regions for all to authenticated
  using (has_permission(auth.uid(), 'region:manage', null))
  with check (has_permission(auth.uid(), 'region:manage', null));

-- ---------- properties ----------
create policy properties_read on properties for select to authenticated
  using (has_permission(auth.uid(), 'property:read', id));
create policy properties_create on properties for insert to authenticated
  with check (has_permission(auth.uid(), 'property:create', null));
create policy properties_update on properties for update to authenticated
  using (has_permission(auth.uid(), 'property:update', id) or has_permission(auth.uid(), 'property:archive', id))
  with check (has_permission(auth.uid(), 'property:update', id) or has_permission(auth.uid(), 'property:archive', id));

-- ---------- property sub-tables: gated by parent property read/update ----------
create policy pbh_read on property_brand_history for select to authenticated
  using (has_permission(auth.uid(), 'property:read', property_id));
create policy pbh_write on property_brand_history for all to authenticated
  using (has_permission(auth.uid(), 'property:update', property_id))
  with check (has_permission(auth.uid(), 'property:update', property_id));

create policy poh_read on property_owner_history for select to authenticated
  using (has_permission(auth.uid(), 'property:read', property_id));
create policy poh_write on property_owner_history for all to authenticated
  using (has_permission(auth.uid(), 'property:update', property_id))
  with check (has_permission(auth.uid(), 'property:update', property_id));

create policy pc_read on property_contacts for select to authenticated
  using (has_permission(auth.uid(), 'property:read', property_id));
create policy pc_write on property_contacts for all to authenticated
  using (has_permission(auth.uid(), 'property:update', property_id))
  with check (has_permission(auth.uid(), 'property:update', property_id));

-- ---------- lifecycle task definitions: read-all seed; no client writes ----------
create policy ltd_read on lifecycle_task_definitions for select to authenticated using (true);

-- ---------- property_lifecycle_tasks ----------
create policy plt_read on property_lifecycle_tasks for select to authenticated
  using (has_permission(auth.uid(), 'task:read', property_id));
create policy plt_update on property_lifecycle_tasks for update to authenticated
  using (has_permission(auth.uid(), 'task:update_status', property_id) or has_permission(auth.uid(), 'task:assign', property_id))
  with check (has_permission(auth.uid(), 'task:update_status', property_id) or has_permission(auth.uid(), 'task:assign', property_id));

-- ---------- journal ----------
create policy journal_read on journal_entries for select to authenticated
  using (has_permission(auth.uid(), 'journal:read', property_id));
create policy journal_write on journal_entries for insert to authenticated
  with check (has_permission(auth.uid(), 'journal:write', property_id) and author_id = auth.uid());
create policy journal_update on journal_entries for update to authenticated
  using (
    has_permission(auth.uid(), 'journal:delete_any', property_id)
    or (has_permission(auth.uid(), 'journal:delete_own', property_id) and author_id = auth.uid())
  )
  with check (
    has_permission(auth.uid(), 'journal:delete_any', property_id)
    or (has_permission(auth.uid(), 'journal:delete_own', property_id) and author_id = auth.uid())
  );

create policy jer_read on journal_entry_reactions for select to authenticated
  using (exists (select 1 from journal_entries j where j.id = entry_id and has_permission(auth.uid(), 'journal:read', j.property_id)));
create policy jer_write on journal_entry_reactions for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy jea_read on journal_entry_attachments for select to authenticated
  using (exists (select 1 from journal_entries j where j.id = entry_id and has_permission(auth.uid(), 'journal:read', j.property_id)));
create policy jea_write on journal_entry_attachments for all to authenticated
  using (exists (select 1 from journal_entries j where j.id = entry_id and has_permission(auth.uid(), 'journal:write', j.property_id)))
  with check (exists (select 1 from journal_entries j where j.id = entry_id and has_permission(auth.uid(), 'journal:write', j.property_id)));

-- ---------- TTV ----------
create policy ttv_events_read on ttv_events for select to authenticated
  using (has_permission(auth.uid(), 'property:read', property_id));
create policy ttv_events_write on ttv_events for all to authenticated
  using (has_permission(auth.uid(), 'property:update', property_id))
  with check (has_permission(auth.uid(), 'property:update', property_id));

create policy ttv_params_read on ttv_parameters for select to authenticated using (true);
create policy ttv_params_admin on ttv_parameters for all to authenticated
  using (get_user_role(auth.uid()) = 'admin') with check (get_user_role(auth.uid()) = 'admin');

-- ---------- user_invitations: user:invite only ----------
create policy invitations_all on user_invitations for all to authenticated
  using (has_permission(auth.uid(), 'user:invite', null))
  with check (has_permission(auth.uid(), 'user:invite', null));
