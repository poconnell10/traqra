# Revploy

Internal FPG operations platform for hotel **property** onboarding and
implementation. Not customer-facing. Tracks each property through a three-phase
onboarding lifecycle (**Data → Configuration → Provisioning**), surfaces four
continuously-updating **TTV** scores, and keeps a structured journal of all
activity against a property.

Built to **Revploy Technical Specification v1.1** — that document is the single
source of truth. Where this README and the spec differ, the spec governs.

> **Property is the unit of work.** Brands, owners, and regions are metadata on
> properties, never first-class operational entities (Guardrail #1).

---

## Stack

| Layer | Choice |
|---|---|
| Framework | React 18 (function components) + TypeScript 5 (strict) |
| Build | Vite 5 |
| Styling | Tailwind v3 + CSS-variable design tokens (shadcn-style primitives) |
| Backend | Supabase (Postgres 15) |
| Auth | AWS Cognito (groups → roles) |
| Data | Supabase JS v2 · React Query v5 |
| Forms | React Hook Form + Zod · Routing: React Router v6 |

## Getting started

```bash
npm install
cp .env.example .env.local      # fill in Supabase + Cognito values
npm run dev                     # http://localhost:5173
```

Useful scripts: `npm run build`, `npm run typecheck`, `npm run lint`, `npm run format`.

## Database

Migrations are applied **in order** (`supabase/migrations/001…014`). The sequence
matters — functions, tables, seeds, gates, RLS, and triggers build on each other.

```bash
supabase db reset               # apply all migrations to a local DB
# or push to a linked project:
supabase db push
```

Key pieces:

- **Foundation functions** (`001`) — `uuidv7()`, `generate_display_code()`,
  `has_permission()`, `get_user_role()`, and `dispatch_event()` (the **sole** write
  path to `event_outbox`, Guardrail #5).
- **Three hard gates** (`006`) enforced by database triggers (DL-RS-005):
  1. Configuration locked until `data_integrity_validation` is complete.
  2. Provisioning locked until **all** Configuration tasks are complete.
  3. Activation locked until `prov_activation_readiness` is complete **and** both
     `salesforce_id` and `ingauge_id` are set.
- **TTV scoring engine** (`010`–`011`) — `ttv_events` + tunable `ttv_parameters`,
  with the full state machine / time-multiplier / banked-delay algorithm exposed
  through `get_ttv_data|configuration|provisioning|overall()`,
  `get_ttv_by_category()`, `get_ttv_events()`, and `get_risk_from_ttv()`.
- **RLS everywhere** (`012`) — no feature ships without it (Guardrail #2).
- **Event triggers** (`013`) — emit events and write system journal entries on
  property/task state changes.
- **Cognito sync** (`014`) — `sync_role_from_cognito()` maps `cognito:groups` to a
  role assignment on login; scope stays admin-managed.

### Edge functions

| Function | Schedule | Purpose |
|---|---|---|
| `events-dispatcher` | every 60s | Drain `event_outbox`, fan out, mark processed |
| `ttv-daily-scorer` | daily | Accrue `d_bank` for overdue events, fire level-change notifications, emit `ttv.score_updated` |

## Frontend layout

```
src/
  modules/      dashboard · properties/{detail,tasks,journal,settings} · admin/{users,brands,owners,regions} · logs · auth
  shared/       rbac/can.ts · events/{publish,schemas}.ts · components/primitives · hooks · lib/{tokens,utils,supabase}.ts
  layouts/      AppLayout (navy sidebar, gold active state)
  routes/       React Router config (§8)
```

Module boundaries are enforced at ESLint **error** level: code under
`modules/<m>` must not import another module's internals — share through
`shared/*`.

## Design tokens

FPG palette: **navy** (structure) + **gold** (accent), plus semantic colors
(`success`/`warning`/`danger`/`info`/`muted`). Every color carries a defined
meaning and is never used decoratively (Guardrail #6). Tokens are single-sourced
in `src/index.css` and mirrored in `src/shared/lib/tokens.ts`.

## Build status

This repository is the **foundation scaffold**: full data layer (migrations,
RLS, triggers, TTV engine, edge functions), design system, app shell, routing,
RBAC/event client wrappers, and the Business Dashboard. The remaining module
interiors (task tracker interactions, journal composer, create-property form,
admin CRUD, logs viewer) are scaffolded as governed stubs that document their
spec section and planned surface, and are built out in follow-up passes.
