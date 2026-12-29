# Architecture — Medbandhu (DeskcommCRM)

> One-page overview. The depth lives in `docs/specs/` and `docs/stories/epics/MASTER.md`.
> Map of all the documentation: [`docs/index.md`](docs/index.md).
> Real state of the implementation (what is ready and what is incomplete): [`docs/current-state.md`](docs/current-state.md).

## Layers

- **App (Next.js 16 App Router)**: UI + Route Handlers in the same repo. Server Components by default, Client only where state is needed. The edge middleware is in `proxy.ts` (Next 16 renamed `middleware.ts` → `proxy.ts`).
- **DB (Supabase Postgres)**: RLS on every tenant-aware table through `fn_user_org_ids()`. Versioned migrations in `supabase/migrations/`.
- **Auth (Supabase Auth + `@supabase/ssr`)**: SameSite=Strict cookie. Always `getUser()` on the server, never `getSession()`. **TOTP MFA is optional and turned on by the administrator**: two independent policies that add up (`platform_admins.mfa_required` and `organizations.settings.security.mfa_required`), both **not required** by default; the pure rule is in `lib/auth/politica-mfa.ts`. This line used to say "forced for admin/super-admin", which was the old rule: since `install.sh` creates the owner as platform admin, every self-hosted installation got a full-screen block right after onboarding. Registering a factor and proving it are different things: whoever HAS a factor always proves it in the session, whatever the policy.
- **Realtime (Supabase Realtime)**: `postgres_changes` for inbox/kanban; `broadcast` for light signals.
- **Storage (Supabase Storage)**: private `whatsapp-media` bucket, signed URLs.
- **WhatsApp (WAHA Plus / NOWEB engine)**: HMAC-SHA512 webhooks; anti-ban throttle; STOP detection.
- **Queues (light event sourcing)**: `event_log` table + workers through cron. A Postgres trigger NEVER makes HTTP calls.
- **Rate limit (Upstash Redis)**: **fixed window** counter (`INCR` + `EXPIRE`) in `lib/ai/dispatcher/rate-limit.ts`, with an in-memory fallback when Redis is missing. To see who calls it today, count instead of quoting: `grep -rln 'checkRateLimit(' app lib --include='*.ts' | grep -v '\.test\.'`. See [`docs/threat-model.md`](docs/threat-model.md) §T1.
- **AI (Vercel AI Gateway)**: Anthropic first, OpenAI as backup for embeddings.
- **Observability (Sentry)**: `beforeSend` scrubs PII (ID number/email/phone) and sensitive headers.

## Multi-tenancy

`organization_id uuid not null` on every tenant-aware table. RLS through a helper. The service role bypasses RLS, so admin handlers **MUST** filter by `organization_id` by hand, taken from a trusted source (cookie/JWT/webhook secret/path token), never from the body.

Details: [`docs/specs/01-spec-platform-base.md`](docs/specs/01-spec-platform-base.md).

## REST API `/api/v1/`

- JSON snake_case. UUID v4. ISO-8601 UTC. Money as `_cents` + `currency`.
- `ok()` / `fail()` wrappers in `lib/api/wrappers.ts`.
- Dual auth: session cookie (frontend) or `Authorization: Bearer tok_...` (server-to-server).
- `X-Request-Id` on every response, injected in `proxy.ts` and matched with the audit log.
- `Idempotency-Key` is the contract for creation POSTs. Two routes store their own receipt (`lgpd/requests/[id]/approve` and `admin/tenants`), and the helper `lib/api/idempotency.ts` (reserves the key before the effect, with a 60s window; 24h receipt in `idempotency_keys`) serves the others that already use it, including appointment creation, where REST and MCP reach the same handler and the agent runtime derives the key from `sourceJobId` + a hash of the validated input. If the process dies between the effect and the receipt, a new run after the reservation expires can still repeat the effect. It does **not** cover the other creation routes yet. Measure instead of quoting: `grep -rln 'comIdempotencia' app --include='*.ts' | grep -v '\.test\.'`.
- Details: [`docs/specs/01-spec-platform-base.md`](docs/specs/01-spec-platform-base.md) §API.

## How a request flows

**Authenticated tenant route** (`/api/v1/*`, 166 handlers):

```
request → proxy.ts (X-Request-Id, x-pathname; isPublicPath? → bypass;
                    otherwise validates the Supabase session via the sb-deskcomm-auth cookie)
        → route handler:
             1. Zod validates the external input
             2. guard: requireRole() | requirePlatformAdmin() | secret/HMAC
             3. resolveActiveOrg() → organization_id from a trusted source (never from the body)
             4. query (RLS through the session client, or a manual org filter with service role)
             5. audit() fire-and-forget if something changed
             6. ok(data, meta) | fail(code, message, status)
```

**Entries without a cookie:** `/api/v1/cron/*` (Bearer `INTERNAL_CRON_SECRET`, fail-closed),
`/api/mcp` (Bearer `tok_...` against `api_tokens`),
`/api/v1/webhooks/*` (HMAC + path token). Full inventory in
[`docs/threat-model.md`](docs/threat-model.md) §1.

**A turn of the AI agent:** inbound WhatsApp → HMAC + idempotency → `event_log` →
worker → `runAgentTurn` (RAG + MCP tools) → before-send guardrails → WAHA adapter →
handoff to a person if triggered. Diagram: [`docs/architecture/agent-turn.html`](docs/architecture/agent-turn.html).

## Event log + workers

Postgres triggers write rows to `event_log`. Workers (cron / Realtime listener) read them and run the side effects. Idempotency through `unique (organization_id, external_id)` + catching `code === '23505'`.

Workers live in `workers/` (`ai-response`, `ai-sentiment`, `rag-indexer`, `media-persist`,
`media-derive`, `lgpd-export`, `lgpd-redact`, `storage-cleanup`, `agent-worker`), drained
by the 10 endpoints in `app/api/v1/cron/`. Contract: [`docs/specs/07-spec-events-workers.md`](docs/specs/07-spec-events-workers.md).

## External integrations

| Service | Use | Where | If missing |
|---|---|---|---|
| **Supabase** | Postgres + Auth + Realtime + Storage | `lib/supabase/{browser,server,admin}.ts` | the app doesn't start (always required) |
| **WAHA Plus** (NOWEB) | WhatsApp: sending, receiving, multi-number sessions | `lib/waha/` | channel unavailable; required in production |
| **Upstash Redis** | rate limit + RAG debounce | `lib/ai/dispatcher/rate-limit.ts`, `lib/ai/rag/debounce.ts` | falls back to memory with a `warn` |
| **Vercel AI Gateway** | LLM + embeddings (`@ai-sdk/anthropic\|openai\|google`) | `lib/ai/` | the agent doesn't reply |
| **Nuvemshop** | e-commerce: orders, products, privacy webhooks | `lib/nuvemshop/` | optional (`NUVEMSHOP_ENABLED`) |
| **Sentry** | errors + performance, `beforeSend` cleans PII | `sentry.*.config.ts`, `instrumentation*.ts` | optional |
| **Resend** | transactional email (team invitation) | `lib/email/` | optional; the invitation becomes copy-to-clipboard |
| **MCP** | CRM offered as tools for agents | `app/api/mcp/`, `lib/mcp/` | — |

## Hardening

- Error boundaries in `app/error.tsx`, `app/app/error.tsx`, `app/(public)/error.tsx`, `app/global-error.tsx` (Sentry capture + visible eventId).
- Custom 404/403/500/503 pages.
- Loading skeletons on P0 routes.
- E2E Playwright + axe-core.
- Details: [`docs/stories/epics/EPIC-12-hardening.md`](docs/stories/epics/EPIC-12-hardening.md).

## Where to look deeper

- [`docs/prd/`](docs/prd/) — PRDs (vision, MVP scope, KPIs, base platform, customer 360, WhatsApp, pipeline, AI-RAG, Nuvemshop).
- [`docs/specs/`](docs/specs/) — technical specs with SQL schema and payloads.
- [`docs/business-rules/`](docs/business-rules/) — business rules outside the code.
- [`docs/stories/epics/MASTER.md`](docs/stories/epics/MASTER.md) — execution plan by epic/wave.
- [`CLAUDE.md`](CLAUDE.md) — non-negotiable conventions (multi-tenancy, idempotency, RBAC, privacy, WAHA, anti-patterns).
- [`AGENTS.md`](AGENTS.md) — portable contract for coding agents (any tool).
- [`docs/index.md`](docs/index.md) — index of all the documentation.
- [`docs/harness-audit.md`](docs/harness-audit.md) — how mature the checks are, and their gaps.
- [`docs/threat-model.md`](docs/threat-model.md) — attack surface of a self-hosted installation.
