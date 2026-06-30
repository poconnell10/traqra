-- 007_seed_task_definitions
-- 20 canonical task definitions: 6 Data + 8 Configuration + 6 Provisioning.
-- Seed table; never modified at runtime (§4.5, DL-RS-004).

insert into lifecycle_task_definitions
  (task_key, phase, display_name, description, required_role, is_phase_gate, completion_mode, order_index, timeframe_days)
values
  -- --- Data phase (6) ---
  ('data_ingestion',            'data', 'Data Ingestion',                       'Ingest PMS/POS source data for the property.',        'engineer',   false, 'manual_signoff',     1,  5),
  ('data_quality',              'data', 'Data Quality Review',                  'Review ingested data for completeness and quality.',  'engineer',   false, 'manual_signoff',     2,  3),
  ('data_transformation',       'data', 'Data Transformation',                  'Transform source data into the Revploy schema.',      'engineer',   false, 'manual_signoff',     3,  3),
  ('data_processing',           'data', 'Data Processing',                      'Process transformed data into operational tables.',   'engineer',   false, 'manual_signoff',     4,  3),
  ('data_monitoring',           'data', 'Data Monitoring Setup',                'Configure ongoing data monitoring and alerts.',       'engineer',   false, 'manual_signoff',     5,  2),
  ('data_integrity_validation', 'data', 'Data Extraction & Integrity Validation', 'Validate extracted data integrity. Data phase gate.', 'engineer', true,  'manual_signoff',     6,  2),

  -- --- Configuration phase (8) ---
  ('config_tenant',     'configuration', 'Tenant Configuration',       'Configure the tenant shell for the property.',      'engineer',   false, 'manual_signoff', 7,  3),
  ('config_property',   'configuration', 'Property Configuration',     'Configure property-level settings.',                'engineer',   false, 'manual_signoff', 8,  2),
  ('config_department', 'configuration', 'Department Setup',           'Set up departments and structures.',                'operations', false, 'manual_signoff', 9,  2),
  ('config_products',   'configuration', 'Products Configuration',     'Configure products and revenue categories.',        'operations', false, 'manual_signoff', 10, 3),
  ('config_goals',      'configuration', 'Goals Configuration',        'Configure goals and targets.',                      'manager',    false, 'manual_signoff', 11, 2),
  ('config_incentives', 'configuration', 'Incentives Setup',           'Set up incentive plans.',                           'manager',    false, 'manual_signoff', 12, 2),
  ('config_auditing',   'configuration', 'Audit Trail Configuration',  'Configure audit trail capture.',                    'engineer',   false, 'manual_signoff', 13, 2),
  ('config_training',   'configuration', 'Training Setup',             'Set up training. Configuration phase gate.',        'operations', true,  'manual_signoff', 14, 3),

  -- --- Provisioning phase (6) ---
  ('prov_infrastructure',     'provisioning', 'Infrastructure Provisioning',       'Provision infrastructure for go-live.',                 'engineer',   false, 'manual_signoff',     15, 5),
  ('prov_ingauge_tenant',     'provisioning', 'IN-Gauge Tenant Creation',          'Auto-create IN-Gauge tenant; stamps ingauge_id.',       'engineer',   false, 'auto_with_override', 16, 2),
  ('prov_ingauge_id_confirm', 'provisioning', 'IN-Gauge ID Confirmation',          'Confirm the IN-Gauge tenant ID on the property.',       'engineer',   false, 'manual_signoff',     17, 1),
  ('prov_salesforce_link',    'provisioning', 'Salesforce Record Linkage',         'Link the Salesforce CRM record; sets salesforce_id.',   'operations', false, 'manual_signoff',     18, 1),
  ('prov_connectivity_test',  'provisioning', 'Connectivity & Integration Test',   'Run connectivity and integration tests.',               'engineer',   false, 'manual_signoff',     19, 3),
  ('prov_activation_readiness','provisioning', 'Activation Readiness Sign-off',     'Final activation gate. Admin sign-off; validates IDs.', 'admin',      true,  'manual_signoff',     20, 1);
