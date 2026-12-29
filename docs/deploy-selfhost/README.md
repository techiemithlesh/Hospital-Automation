# Self-hosted CRM — installation on a VPS (with the AI agent)

> Open source sales operating system with a built-in AI agent (WhatsApp through WAHA), for any business
> that sells by talking. This guide starts EVERYTHING on a VPS with `docker compose`: web app, agent
> worker, WAHA and a proxy with automatic HTTPS. Estimated time: ~30 min.

> For a client, use the installer and the [client setup checklist](../CLIENT-SETUP.md). This guide is the manual path.

## What you need first

| Item | Where to get it |
|---|---|
| Linux VPS (2 vCPU / 4 GB+) with Docker | any provider |
| A domain pointed to the VPS (A record) | your DNS |
| **Supabase** project (the free plan works; watch the quota in Settings → Usage, see the [cost runbook](../runbooks/custo-e-cota-do-supabase.md)) | supabase.com: it is the CRM's Postgres+Auth+Storage |
| **Anthropic** key (or add your own key later on the screen) | console.anthropic.com |
| A WhatsApp number for the agent | any SIM/phone |

> **Why Supabase and not a Postgres in the compose?** The CRM uses Supabase's Auth, Storage and RLS
> natively. The supported path is a Supabase project (cloud, free tier). Self-hosted Supabase also works,
> but this guide doesn't cover it.

### The Supabase project's region

Create the project in the region **closest to the VPS that runs the compose**: VPS in India →
`South Asia (Mumbai)`, `ap-south-1`. The app, the agent's worker and WAHA query the database on every screen and
every message: a database and a VPS on different continents add tens of milliseconds per round trip, on
every operation. **The region can't be changed after the project is created**: changing it means creating
another project and migrating the data.

## 1. Clone and configure

```bash
git clone https://github.com/techiemithlesh/Hospital-Automation.git DeskcommCRM && cd DeskcommCRM
cp .env.hostgator.example .env   # the production template (.env.example is the development one)
```

Edit `.env` and fill in (minimum):

- **Supabase** (your project's Settings → API): `NEXT_PUBLIC_SUPABASE_URL`,
  `NEXT_PUBLIC_SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`
  > Optional: `SUPABASE_SERVER_URL`. Only when your Supabase runs **on the same network** as the app (Kong,
  > self-host): fill it with the internal address (for example `http://kong:8000`) and the **server's**
  > requests use that short path. It doesn't replace the public one: the browser still talks to the public
  > URL (Auth, Realtime and Storage), and the links the app hands out come from it (media, avatar, privacy
  > PDF and the Google login redirect). Empty, everything works as before.
- **Direct database** (Settings → Database → connection string): `SUPABASE_DB_URL`
  > This is the **app's** connection. What changes the **schema** (`create extension`, `baseline.sql`,
  > promoting the owner, the backup's `pg_dump`) can use another one: `SUPABASE_DB_ADMIN_URL`. It is
  > **optional**; empty, everything runs through the one above (the cloud case: the pooler string is
  > already privileged). Fill it in when the Postgres is **yours** and the one above is a smaller role.
  > See §2.
- **Domain**: `DOMAIN`, `NEXT_PUBLIC_APP_URL=https://YOUR_DOMAIN`, `WAHA_WEBHOOK_BASE_URL=http://app:3000`
  > The stack's WAHA calls the app through Docker's internal network, never through the domain: the global
  > webhook route only serves the internal network.
  > Running WITHOUT TLS (for example `http://IP:PORT`, without Caddy)? It is enough for `NEXT_PUBLIC_APP_URL`
  > to start with `http://`: the session cookie stops being `Secure` and login works. With `https://`,
  > `Secure` is always on.
  >
  > Over `http://` the app works fully: the three Web APIs that disappear outside a secure context are
  > handled (the `Secure` cookie, `crypto.randomUUID` and `navigator.clipboard`). Even so, HTTPS through
  > Caddy is recommended for production.
- **Secrets** (generate each with `openssl rand -base64 32`): `INTERNAL_SECRET`, `INTERNAL_CRON_SECRET`,
  `CPF_ENCRYPTION_KEY`, `AI_CRED_AES_KEY`, `WAHA_BYO_ENCRYPTION_KEY`, `IMPERSONATE_COOKIE_SECRET`,
  `LGPD_SIGNING_KEY`, `SRH_TOKEN`
- **WAHA**: `WAHA_API_KEY` (make one up), `WAHA_API_KEY_SHA512`
  (`echo -n "$WAHA_API_KEY" | shasum -a 512 | awk '{print $1}'`), `WAHA_HMAC_SECRET`
- **AI**: `ANTHROPIC_API_KEY` (or leave it empty and add the key later at `/app/ai/credentials`, where it is
  stored encrypted)

## 2. Apply the schema to Supabase

```bash
# once, from your computer or the VPS (needs psql):
# NEW Supabase project: first enable the extensions the schema uses
DDL="${SUPABASE_DB_ADMIN_URL:-$SUPABASE_DB_URL}"   # the database owner's, if there is one
psql "$DDL" -v ON_ERROR_STOP=1 -c \
  'create extension if not exists vector with schema public;
   create extension if not exists citext with schema public;
   create extension if not exists pg_trgm with schema public;'
psql "$DDL" -v ON_ERROR_STOP=1 -f supabase/baseline.sql
```

`baseline.sql` is idempotent: it creates the whole CRM + the agent's tables (migrations 0001→current). To
**update** an existing installation, run the same command again, **with the same flag**: re-applying gives no
errors. This has been true since 2026-08-13 (issue #184), and the `invariants` job proves it by re-applying
with the flag.

> **Using your own Postgres instead of Supabase?** FIRST apply `scripts/selfhost-prelude.sql` (the
> roles/schemas/extensions the dump assumes). Limit: auth/storage become stubs. The app's login needs a real
> Supabase; the worker/agent work fully.

Also create the worker's own role (safer than using the superuser):

```sql
create role agent_worker login password 'CHANGE-THIS-PASSWORD' bypassrls;
grant usage on schema public to agent_worker;
grant select, insert, update, delete on all tables in schema public to agent_worker;
grant usage, select on all sequences in schema public to agent_worker;
grant execute on all functions in schema public to agent_worker;

-- Functions and tables created by a FUTURE migration don't get the grants above; only objects that
-- already exist when this block runs do. `update.sh` re-applies `baseline.sql`, which re-issues default
-- privileges only for postgres/anon/authenticated/service_role, so agent_worker is left out.
-- Mirror the same convention (`FOR ROLE "postgres"`) so everything the owner creates from now on can
-- already be reached by the worker:
alter default privileges for role "postgres" in schema public grant execute on functions to agent_worker;
alter default privileges for role "postgres" in schema public grant usage, select on sequences to agent_worker;
alter default privileges for role "postgres" in schema public grant select, insert, update, delete on tables to agent_worker;

-- The audit is insert-only for every role: the worker writes and reads `api_audit_log`, never changes or
-- deletes. `baseline.sql` reaffirms this on every `update.sh` (migration 0525), whatever the role is called.
revoke update, delete, truncate on table public.api_audit_log from agent_worker;
```
If the **owner's** role in your installation isn't `postgres` (for example, you use a superuser with another
name), replace `for role "postgres"` with that name in the `alter default privileges` lines: it is the role
`baseline.sql` runs as, and the one the default ACL follows.

Point `SUPABASE_DB_URL` in `.env` to the worker's role, and keep the **owner's** connection in
`SUPABASE_DB_ADMIN_URL`.

To check which is which in your installation, without trusting this text:

```bash
# each line says "call to Postgres → with which string"
grep -nE '(psql|pg_dump) "' hostgator-setup-kit/*.sh
```

`url_do_schema` (in `hostgator-setup-kit/_common.sh`) resolves it: it uses `SUPABASE_DB_ADMIN_URL` and, when
absent or empty, falls back to `SUPABASE_DB_URL`.

Two consequences worth knowing before choosing where to declare it:

- `docker-compose.prod.yml` gives the whole `.env` to `app`, `worker` and, with telephony, `voice-agent`
  (`env_file: .env`), and every service that receives `.env` neutralizes it in `environment:`, so declaring it
  there doesn't expose it. To keep it out of the file, pass it only in the command:
  `SUPABASE_DB_ADMIN_URL='...' bash hostgator-setup-kit/install.sh`.
- On the other hand, `update.sh` runs **by itself** (the `agent.sh` cron) and is what delivers a new migration to
  the installation. Without the key in `.env`, each update needs your hand.

`install.sh` **never writes** `SUPABASE_DB_ADMIN_URL` to `.env`: if it is there, you put it there.

## 3. Start

```bash
docker compose -f docker-compose.prod.yml up -d
```

> The app's image comes ready from GHCR (`APP_IMAGE` in `.env`). To build locally (fork/no registry): add `-f docker-compose.build.yml` and run `... build` before `up` (needs
> ≥4 GB of RAM; ~15-25 min).

It starts: `caddy` (automatic HTTPS through Let's Encrypt) → `app` (CRM) → `worker` (24/7 agent) → `waha`
(WhatsApp) → `redis`/`srh` → `scheduler` (crons).

Check: `docker compose -f docker-compose.prod.yml ps`, everything `healthy`. The worker logs
`agent-engine pronto` ("ready": `docker compose logs worker`).

## 3.5 Auth emails (creating an account and recovering the password)

The app has self-service sign-up (`/signup`) and password recovery (`/login/forgot`). Both depend on Supabase
Auth's email arriving with a link to `https://YOUR_DOMAIN/auth/confirm`.

**The automatic path (recommended):** with a Personal Access Token exported,

```bash
export SUPABASE_ACCESS_TOKEN=sbp_...      # supabase.com/dashboard/account/tokens
bash hostgator-setup-kit/marca-emails.sh
```

It uploads the subject and body of both emails **with your installation's brand** (`APP_NAME` in `.env`), sets
`Site URL` and `Redirect URLs`, and **reads back what it wrote** to prove the API accepted it. `install.sh` already
calls it when the token is in the environment. Without the token, it prints the manual step and exits without
breaking anything.

**The manual path:** in the Dashboard →

1. **Authentication → Sign In / Up**: turn on *Allow new users to sign up* and keep *Confirm email* on.
   **Exception:** with the installation set to invitation-only sign-up (`/admin/cadastro`), **turn off** *Allow new
   users to sign up*. When on, anyone can create an account directly in Supabase with the public key that goes to the
   browser, bypassing the CRM (#1653). Invitations still work: with public sign-up closed, the app creates the guest's
   account through the admin API, on the server. Back to "open" or "with approval"? Turn it on again, or sign-up on
   the screen fails.
2. **Authentication → URL Configuration**: `Site URL = https://YOUR_DOMAIN` and add
   `https://YOUR_DOMAIN/auth/confirm` to *Redirect URLs*.
3. **Authentication → Email Templates**: change the link in the *Confirm signup* and *Reset password* templates to
   the server-side flow:

   ```html
   <!-- Confirm signup -->
   <a href="{{ .RedirectTo }}&token_hash={{ .TokenHash }}">Confirm email</a>
   <!-- Reset password -->
   <a href="{{ .RedirectTo }}&token_hash={{ .TokenHash }}">Reset password</a>
   ```

   ⚠️ **`&`, never `?`.** The app already sends `.RedirectTo` with `?type=` included (`app/actions/auth/signUp.ts` and
   `requestPasswordReset.ts`), so a `?` here produces `...?type=signup?token_hash=...`: the browser stops seeing
   `token_hash` as a parameter and `/auth/confirm` sends the user to `/login?error=link_invalido`, with a correct link.

   The link opens the **Confirm access** screen, with a **Continue** button, on purpose: the token works once, and link
   checkers (Hotmail/Outlook Safe Links, corporate email gateways) open every link on delivery. The button is what uses
   the token.

4. **Your own SMTP** (Authentication → SMTP): Supabase's built-in sender has a low limit (~2 emails/h). Set up
   Resend/SES/etc. for production. This is about sending VOLUME: editing the email's body **doesn't** need your own SMTP.

5. **Login attempt limit** (Authentication → Rate Limits): keep the default values and don't raise them. Lowering them
   also hurts: everyone logging in through the CRM reaches Supabase from the same address, your server's, and the whole
   team shares the quota. On the Team and Enterprise plans, in Authentication → Hooks, turn on *Password Verification
   Attempt* and *MFA Verification Attempt*: type *Postgres*, schema `public`, function
   `fn_limite_de_tentativas_do_auth`. **Only save if the function appears in the list**; if it doesn't, update the CRM
   first. A hook pointing to a function that doesn't exist stops everyone from logging in. On any plan, ask
   administrators to use two-step verification (Settings › Security).

6. **How long the email link lasts** (Authentication → Sign In / Providers → Email): use *Email OTP Expiration* of
   `3600` seconds (1 hour) and *Email OTP Length* of `10`. The CRM logs in through the email's link; nobody types the
   code.

   On single-server the kit handles steps 5 and 6 by itself.

**Self-hosted GoTrue:** the equivalent by env: `GOTRUE_DISABLE_SIGNUP=false` (`true` for "invitation only", for the same
reason as step 1; in the official self-hosted Supabase the `.env` key is `DISABLE_SIGNUP`. In the single-server kit,
`update.sh` writes this key from the installation's mode. A change made at `/admin/cadastro` only reaches Supabase at the
next update, in both directions), `GOTRUE_MAILER_AUTOCONFIRM=false`, `GOTRUE_MAILER_OTP_LENGTH=10`,
`GOTRUE_MAILER_OTP_EXP=3600`, `GOTRUE_SITE_URL=https://YOUR_DOMAIN`,
`GOTRUE_URI_ALLOW_LIST=https://YOUR_DOMAIN/auth/confirm`, `GOTRUE_SMTP_{HOST,PORT,USER,PASS}` and
`GOTRUE_MAILER_TEMPLATES_{CONFIRMATION,RECOVERY}` pointing to the **app's own routes**:

```bash
GOTRUE_MAILER_TEMPLATES_CONFIRMATION=https://YOUR_DOMAIN/email-templates/confirmation
GOTRUE_MAILER_TEMPLATES_RECOVERY=https://YOUR_DOMAIN/email-templates/recovery
GOTRUE_MAILER_SUBJECTS_CONFIRMATION="Confirm your email · YOUR BRAND"
GOTRUE_MAILER_SUBJECTS_RECOVERY="Reset your password · YOUR BRAND"
```

The limit on password and two-step verification attempts uses the function `fn_limite_de_tentativas_do_auth`, which comes
in `baseline.sql`. Turn the hooks on only after applying the baseline to this database: with the hook on and the function
missing, login returns an error. In the single-server kit, `update.sh` takes care of it.

```bash
GOTRUE_HOOK_PASSWORD_VERIFICATION_ATTEMPT_ENABLED=true
GOTRUE_HOOK_PASSWORD_VERIFICATION_ATTEMPT_URI=pg-functions://postgres/public/fn_limite_de_tentativas_do_auth
GOTRUE_HOOK_MFA_VERIFICATION_ATTEMPT_ENABLED=true
GOTRUE_HOOK_MFA_VERIFICATION_ATTEMPT_URI=pg-functions://postgres/public/fn_limite_de_tentativas_do_auth
```

The subject follows the installation's language (`APP_LOCALE`), so the header matches the body the app serves. On
single-server the subject has no brand (the reseller's brand is in the database); in the cloud, `marca-emails.sh` adds
` — <APP_NAME>`. A subject already written by hand in `.env` stays as it is.

The app serves the template with the brand resolved **from the database**, so changing the name, color or logo in
**Settings › Brand** reaches the email by itself within 10 minutes (`GOTRUE_MAILER_TEMPLATE_MAX_AGE`), without restarting
anything.

> ⚠️ **It must be an `http(s)` URL. A file path does NOT work, and fails silently.** GoTrue appends anything that doesn't
> start with `http` to `SITE_URL` and does a GET (`supabase/auth` v2.196.0,
> `internal/mailer/templatemailer/template.go:456`). Pointing to `/opt/.../confirmation.html` makes it fetch
> `https://YOUR_DOMAIN/opt/.../confirmation.html`, get the login screen's HTML and **send that to the client's inbox**.
> Measured on 2026-09-09 in a real installation: Gmail marked it as phishing.

`bash hostgator-setup-kit/marca-emails.sh --render-em <dir>` still exists to **inspect** the HTML first, or for those who
prefer to serve the templates themselves, at an HTTP address of theirs, never as a file path.

**A new account logged in without a company** (empty side menu, Settings with only the title)? Open
`https://YOUR_DOMAIN/get-started`: there the person enters the company's name and goes on to onboarding. The cause is
usually the email template: the company is created at `/auth/confirm`, and with Supabase's default template the link
doesn't pass through it (go back to step 3 above).

## 4. Connect WhatsApp

1. Open `https://YOUR_DOMAIN/app` and create your account/organization.
2. Go to the connections/channels screen → add a number → scan the QR with the agent number's WhatsApp (Linked devices →
   Link a device).
3. The status becomes **WORKING**. (If it is stuck at SCAN_QR_CODE, generate a new QR; the worker's watchdog keeps the
   status in sync by itself.)

## 5. Create the agent (all on the screen)

1. **AI agents → New agent**: name, persona (system prompt), model, credential, the connected number, tools (reading
   leads/pipelines and so on) and handoff keywords.
2. **Publish**. From the next turn, the agent replies with that configuration. Editing creates a new version; publishing
   switches a pointer; going back is one click.
3. Send a WhatsApp message from another number to the connected number. The reply appears in the **Inbox** with the AI
   badge.

## 6. Operation

- **Daily backup** (from your crontab on the VPS):
  `0 3 * * * /path/repo/scripts/backup-db.sh /var/backups/deskcomm`
  (restore with
  `pg_restore --clean --no-owner -d "${SUPABASE_DB_ADMIN_URL:-$SUPABASE_DB_URL}" file.dump`;
  `--clean` drops and recreates objects, which is the database owner's job)
- **Flywheel** (self-improvement): the worker judges real conversations every 6h (`FLYWHEEL_INTERVAL_MS`) and records
  PROPOSALS for improving the prompt in `flywheel_distiller_proposals`. Nothing is applied by itself: review it and paste
  the point into the agent's prompt on the screen, publishing a new version.
- **Updating**: `bash hostgator-setup-kit/update.sh`. It pulls the published tag, re-applies `baseline.sql` (idempotent),
  starts it and makes a backup first. Don't use `up -d --build` for this: **on a VPS
  with its own reverse proxy, `up -d` needs both compose files**. Leaving out `-f docker-compose.traefik.yml` recreates the
  container without the routing labels and the whole domain answers 404, with a `healthy` container. Behind NAT (or CGNAT,
  or a network with no incoming traffic), declare `REVERSE_PROXY=cloudflared` in `.env` and use Cloudflare Tunnel. See
  `docs/runbooks/deploy.md` §5.

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| The agent's reply stays `queued` | the session's mirror differs from WAHA | the watchdog reconciles and resends by itself in ≤2 min; see `docker compose logs worker | grep watchdog` |
| Publishing fails with `channel_session_offline` | the session isn't WORKING | reconnect the number |
| Duplicated turn | two dispatch consumers | make sure `AGENT_DISPATCH_CONSUMER=engine` (default): the native cron becomes a no-op |
| The worker doesn't start: "schema do harness ausente" (harness schema missing) | baseline not applied | run step 2 |
