import { SpecStub } from '@/shared/components/SpecStub'

// User Management (§9.5). Cognito drives identity/role; scope is managed here.
export function UserManagement() {
  return (
    <SpecStub
      title="User Management"
      specRef="§9.5 / §5a (Cognito)"
      planned={[
        'List: name, email, role (from Cognito group), scope, status, last active',
        'Assign / refine scope (global / region / property) per user_role_assignments',
        'Pre-configure scope before first login via user_invitations (user:invite)',
        'Deactivate: revoke sessions, set deleted_at on assignment rows (audit retained)',
      ]}
    />
  )
}
