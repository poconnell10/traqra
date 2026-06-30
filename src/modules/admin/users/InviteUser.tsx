import { SpecStub } from '@/shared/components/SpecStub'

// Invite / scope pre-configuration (§8 /admin/users/invite, §5a).
export function InviteUser() {
  return (
    <SpecStub
      title="Invite User"
      specRef="§4.8 / §5a (scope pre-configuration)"
      planned={[
        'Enter email, select role and scope (global / region / property)',
        'Create a user_invitations row to pre-set scope before first Cognito login',
        'Identity provisioning handled by Cognito — no Supabase Auth invite email',
        'Pending invitations listed with expiry countdown',
      ]}
    />
  )
}
