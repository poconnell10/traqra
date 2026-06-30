-- 003_seed_roles_permissions
-- 5 roles, all permission keys, and the role→permission matrix. (§5, §11)

-- --- Roles (§5.1) ---
insert into roles (name, description) values
  ('admin',      'Full platform access, user management, all properties'),
  ('manager',    'Property management, goal/incentive config, reporting'),
  ('engineer',   'Technical tasks, data tasks, configuration tasks'),
  ('operations', 'Department, products, training tasks, journal'),
  ('viewer',     'Read-only access to assigned properties');

-- --- Permission keys (§5.2) ---
insert into permissions (key, description) values
  ('property:create',     'Create a property'),
  ('property:read',       'Read property records'),
  ('property:update',     'Update property fields'),
  ('property:archive',    'Archive a property'),
  ('task:read',           'Read lifecycle tasks'),
  ('task:update_status',  'Update task status'),
  ('task:assign',         'Assign tasks to users'),
  ('journal:read',        'Read journal entries'),
  ('journal:write',       'Create journal entries'),
  ('journal:delete_own',  'Delete own journal entries'),
  ('journal:delete_any',  'Delete any journal entry'),
  ('user:invite',         'Invite users'),
  ('user:read',           'Read user records'),
  ('user:deactivate',     'Deactivate users'),
  ('brand:manage',        'Manage brands'),
  ('owner:manage',        'Manage owners'),
  ('region:manage',       'Manage regions');

-- --- Role → Permission matrix (§5.3) ---
-- Helper inline join: map (role_name, permission_key) pairs.
insert into role_permissions (role_id, permission_id)
select r.id, p.id
from (values
  -- admin: everything
  ('admin','property:create'),('admin','property:read'),('admin','property:update'),
  ('admin','property:archive'),('admin','task:read'),('admin','task:update_status'),
  ('admin','task:assign'),('admin','journal:read'),('admin','journal:write'),
  ('admin','journal:delete_own'),('admin','journal:delete_any'),('admin','user:invite'),
  ('admin','user:read'),('admin','user:deactivate'),('admin','brand:manage'),
  ('admin','owner:manage'),('admin','region:manage'),
  -- manager
  ('manager','property:read'),('manager','property:update'),('manager','task:read'),
  ('manager','task:update_status'),('manager','task:assign'),('manager','journal:read'),
  ('manager','journal:write'),('manager','journal:delete_own'),('manager','user:read'),
  -- engineer
  ('engineer','property:read'),('engineer','task:read'),('engineer','task:update_status'),
  ('engineer','journal:read'),('engineer','journal:write'),('engineer','journal:delete_own'),
  -- operations
  ('operations','property:read'),('operations','task:read'),('operations','task:update_status'),
  ('operations','journal:read'),('operations','journal:write'),('operations','journal:delete_own'),
  -- viewer
  ('viewer','property:read'),('viewer','task:read'),('viewer','journal:read')
) as m(role_name, perm_key)
join roles r on r.name = m.role_name
join permissions p on p.key = m.perm_key;
