# Setup guide

> **Who is this for?** You cloned the repo, copied `.env.example` to `.env.local`, opened the file and wondered what each key is and where to get it. This guide answers that, step by step, assuming nothing is configured yet.
>
> **Estimated time:** 60–90 minutes to fill in everything from zero. You can do it in parts: the app starts with some keys empty (see [Recommended order](#recommended-order)).
>
> **Cost:** nothing to run in development. Every service listed has a free tier. 💳 marks the ones that ask for a card, even on the free plan, only to verify identity.

This is the guide for running the code on a computer. To install on a server, see [`hostgator-setup-kit/README.md`](../hostgator-setup-kit/README.md).

---

## Local install on Ubuntu/VM (PostgreSQL + services in Docker)

On a new Ubuntu VM, run the installer once, from the root of the clone:

```bash
chmod +x ubuntu-local-installer.sh
./ubuntu-local-installer.sh
```

It starts a local Supabase in Docker (PostgreSQL with `pgvector`, Auth, PostgREST,
Storage and Realtime), applies `supabase/baseline.sql`, and starts the app, worker,
scheduler, WAHA and Redis/SRH through `docker-compose.local.yml`. The keys stay only in
`.env.local`, which is not versioned. The first build can take a few minutes and needs
disk space for the Supabase and WAHA images.

The installer also creates the first user and picks a free port for the app.
You do not need to run it again after each restart.

### Daily use

After the first install, use:

```bash
pnpm local:up
pnpm local:status
pnpm local:logs          # or: bash scripts/local-stack.sh logs worker
pnpm local:down
```

`pnpm local:up` checks that the local Supabase is running and checks `.env.local`.
If the file is missing or incomplete, it generates the local URLs and keys for
PostgreSQL/Supabase, WAHA, Redis/SRH and the app. If there is already an `.env.local`
from another environment, it is kept as `.env.local.cloud-backup` first.

To update the code and apply the new version:

```bash
git pull --ff-only
pnpm local:up
```

After editing `.env.local` by hand, also use `pnpm local:up`: the app has to be
recreated and rebuilt to load the new variables. `docker compose restart` alone does
not update the container's environment.

The address and port are shown at the end of the installer. If port 3000 is taken, it
picks the next free one. The local Supabase dashboard is at `http://127.0.0.1:54323`
and WAHA at `http://127.0.0.1:3030`.

> The owner password and the WAHA API key are **random** on each install and printed at
> the end. They are not in this repository, and the WAHA dashboard only answers on
> `127.0.0.1`: from another machine on the network, only the app answers. To choose the
> password yourself, export `OWNER_PASSWORD` first.

> The historical chain of migrations has old dependencies and is not used for a fresh
> install. The helper starts the infrastructure without applying it and loads the
> versioned baseline, which is the self-host install artifact.

## Contents

1. [Before you start](#before-you-start)
2. [Recommended order](#recommended-order)
3. [Supabase: database + auth + storage](#1-supabase-database--auth--storage)
4. [Upstash Redis: rate limit + idempotency](#2-upstash-redis-rate-limit--idempotency)
5. [WAHA: WhatsApp](#3-waha-whatsapp)
6. [Anthropic + Vercel AI Gateway: AI](#4-anthropic--vercel-ai-gateway-ai)
7. [OpenAI or OpenRouter: knowledge base embeddings](#5-openai-or-openrouter-knowledge-base-embeddings)
8. [Sentry: error monitoring](#6-sentry-error-monitoring)
9. [Transactional email: SMTP or Resend](#7-transactional-email-smtp-or-resend)
10. [Nuvemshop: e-commerce integration](#8-nuvemshop-e-commerce-integration)
11. [Keys generated locally](#9-keys-generated-locally-encryption--secrets)
12. [Final check](#final-check)
13. [Troubleshooting](#troubleshooting)
14. [Next steps](#next-steps)

---

<a id="antes-de-começar"></a>

## Before you start

**What you need installed:**
- **Node.js 22**: we recommend [nvm](https://github.com/nvm-sh/nvm). In the repo, run `nvm use` and it picks the right version. The `pnpm test:db` suite requires Node 22+: the tests create the Supabase client, which needs the global `WebSocket` (native only from 22).
- **Docker Desktop**: to run WAHA locally. [Download](https://www.docker.com/products/docker-desktop/).
- **pnpm**: `npm install -g pnpm` (the package manager we use).
- **Git**: you already have it if you cloned the repo.
- **A main email account**: to sign up for several services.
- **A credit card** 💳: some services ask for one only to prove identity, even on the free plan (Supabase, Sentry). Within the free tier they **charge nothing**.

**How `.env.local` works:**
- It lives in the **project root**.
- Each line is `VARIABLE_NAME=value`, with no space before or after `=`.
- Values with special characters go in double quotes (`"value with space"`).
- Variables with `NEXT_PUBLIC_` in the name are **exposed in the browser**: never put a secret there.
- Everything else stays on the server.

**Golden rule:** never commit `.env.local`. It is already in `.gitignore`, but check with `git status` before any push.

---

<a id="ordem-recomendada"></a>

## Recommended order

To run the app as fast as possible with the minimum:

**🟢 Minimum for `pnpm dev` to start without a fatal error (~15 min):**
1. [Supabase](#1-supabase-database--auth--storage): without it nothing works (auth + database).
2. [Keys generated locally](#9-keys-generated-locally-encryption--secrets): `INTERNAL_SECRET`, encryption keys.
3. [Upstash Redis](#2-upstash-redis-rate-limit--idempotency): several routes depend on the rate limit.

**🟡 To test AI features (+10 min):**

4. [Anthropic](#4-anthropic--vercel-ai-gateway-ai) or Vercel AI Gateway.
5. [OpenAI or OpenRouter](#5-openai-or-openrouter-knowledge-base-embeddings): knowledge base embeddings.

**🟡 To test WhatsApp (+15 min):**

6. [WAHA](#3-waha-whatsapp) (runs in Docker and calls the app over the local network).

**⚪ Can stay empty in development:**
- [Sentry](#6-sentry-error-monitoring): errors are not monitored, but the app starts.
- [Email](#7-transactional-email-smtp-or-resend): with no SMTP and no Resend, an invite becomes a link on screen and the privacy export stays pending review; the app starts normally.
- [Nuvemshop](#8-nuvemshop-e-commerce-integration): a Brazilian online-shop platform. **A clinic in India does not need it.**

---

<a id="1-supabase--banco--auth--storage"></a>

## 1. Supabase: database + auth + storage

**What it is:** backend-as-a-service. Your Postgres, authentication, media storage and realtime live here. Without it, nothing works. **Free tier:** 500MB DB + 1GB storage + 50k MAU. Enough for development and prototypes.

> **Hit the limit?** What each quota does when it runs out, how to measure it and the ways out are in the runbook [`runbooks/custo-e-cota-do-supabase.md`](runbooks/custo-e-cota-do-supabase.md), section 0 (in Portuguese).

> **Installing in production on your own VPS?** The steps below create the project on Supabase
> Cloud. The other path is self-hosted Supabase on the **same VPS** as the CRM, with
> `hostgator-setup-kit/install-single-server.sh`: the installer generates the local keys, starts
> Supabase, applies `supabase/baseline.sql` and writes to the CRM's `.env` `SINGLE_SERVER=1`,
> `NEXT_PUBLIC_SUPABASE_URL=https://<domain>` and the `SUPABASE_DB_URL` of the `supabase-db`
> container. There is no dashboard project or Session pooler to copy. It needs at least 4 GB of RAM
> (8 recommended) and about 40 GB of disk, and is for new installs only. The guide is
> [`../.agents/skills/deskcomm-instalar/references/supabase-local.md`](../.agents/skills/deskcomm-instalar/references/supabase-local.md);
> to move from Supabase Cloud, see
> [`runbooks/migrar-para-supabase-local.md`](runbooks/migrar-para-supabase-local.md) (both in Portuguese).

### Step by step

1. Go to <https://supabase.com> → **Start your project** → sign in with GitHub.
2. In the dashboard, click **New project**.
   - **Name:** anything, for example `medbandhu-dev`.
   - **Database password:** click the dice icon to generate one. **Save it in a password manager**: you will need it to apply the schema and the dashboard never shows it again.
   - **Region:** the one **closest to the VPS where the CRM runs**. VPS in India → `South Asia (Mumbai)`, `ap-south-1`; VPS in Brazil → `South America (São Paulo)`. Each screen and each agent turn makes several database queries, and each one travels the distance between the two: a database on another continent adds tens of milliseconds per query, on every page. **The region cannot be changed after the project is created**: changing it means creating another project and moving the data.
   - **Pricing plan:** Free.
3. Click **Create new project**. Wait ~2 minutes while it is set up.
4. When it loads, open **Project Settings** (gear in the side menu) → **API**.

### Where to get the 3 keys

On the **Project Settings → API** screen:

| Field in Supabase | Variable in `.env.local` | Detail |
|---|---|---|
| **Project URL** (e.g. `https://abc123.supabase.co`) | `NEXT_PUBLIC_SUPABASE_URL` | Public URL, may go to the browser |
| **Project API keys → `anon` `public`** | `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Public key. RLS protects the data |
| **Project API keys → `service_role` `secret`** | `SUPABASE_SERVICE_ROLE_KEY` | **CRITICAL**. Bypasses RLS. Never expose it. Never commit it. |

> ⚠️ **Security warning:** `service_role` is the equivalent of the database root password. If it leaks, anyone can read and write everything. In production, change it regularly.

### Apply the database schema

After filling in the 3 variables above:

```bash
# Install the Supabase CLI
brew install supabase/tap/supabase   # macOS
# Or follow https://supabase.com/docs/guides/cli/getting-started for Windows/Linux

# Log in (opens the browser)
supabase login

# Connect to your project (project-ref is in the dashboard URL)
supabase link --project-ref <your-project-ref>

# On a NEW Supabase project, first enable the extensions the schema uses.
# Without them the baseline stops at `type public.vector does not exist`.
psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -c \
  'create extension if not exists vector with schema public;
   create extension if not exists citext with schema public;
   create extension if not exists pg_trgm with schema public;'

# Apply the SCHEMA: the baseline, not the chain of migrations.
# Applying it again is safe: the file is idempotent (issue #184).
psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f supabase/baseline.sql
```

> ⚠️ **Do not use `supabase db push` on a new database.** Migrations `0001`–`0009` and `0013`
> are `SELECT 1;` stubs: the base schema is not in them, and the chain does not build from
> zero. `db push` **finishes without an error** and leaves you with an empty database, which you
> only find out much later. `supabase/baseline.sql` is the real schema and is exactly what
> `hostgator-setup-kit/install.sh` applies on the VPS.
>
> Migrations are still the source of truth for those who **already have** a database and are
> updating it.

If you cannot use the CLI, open **SQL Editor → New query** in the dashboard and paste the contents
of `supabase/baseline.sql`.

### Storage bucket

Side menu → **Storage** → **New bucket**:
- **Name:** `whatsapp-media`
- **Public bucket:** **NO** (leave it unticked: we use signed URLs)

---

<a id="2-upstash-redis--rate-limit--idempotência"></a>

## 2. Upstash Redis: rate limit + idempotency

**What it is:** serverless Redis, used for the API rate limit and the idempotency key cache. **Free tier:** 10k commands/day, 256MB. More than enough for development.

### Step by step

1. Go to <https://upstash.com> → **Sign up** with GitHub.
2. In the dashboard, click **Create Database**.
   - **Name:** `medbandhu-dev`
   - **Type:** Regional (cheaper than Global for development)
   - **Region:** the closest to you, for example `ap-south-1` (Mumbai).
   - **Eviction:** enabled (default).
3. Click **Create**.
4. On the new database's screen, scroll to **REST API**. You will see:

| Field in Upstash | Variable in `.env.local` |
|---|---|
| **UPSTASH_REDIS_REST_URL** (copy button) | `UPSTASH_REDIS_REST_URL` |
| **UPSTASH_REDIS_REST_TOKEN** (click the eye to show it) | `UPSTASH_REDIS_REST_TOKEN` |

> 💡 Upstash shows ready snippets in several formats. The **`.env`** tab already has the right one: just paste.

---

<a id="3-waha--whatsapp"></a>

## 3. WAHA: WhatsApp

**What it is:** a server that connects to WhatsApp and exposes an HTTP API. The installer pins the NOWEB image by architecture: `devlikeapro/waha:latest-2026.11.1` on x86 and `devlikeapro/waha:noweb-arm-2026.11.1` on ARM64, and the compose file sets `WAHA_NOWEB_WA_VERSION=auto-web` so WAHA uses the current WhatsApp Web version (to pin one, put `WAHA_NOWEB_WA_VERSION=2.3000.x` in `.env`). A local test on 2026.7.2 created two CORE sessions at the same time up to `SCAN_QR_CODE`; there was no pairing or real sending. Version/engine and the result of the operation decide compatibility; the tier alone does not block a second number.

> ⚠️ This is the unofficial, QR-code way to connect WhatsApp. WhatsApp can restrict or ban a number that uses it. For a clinic's main number, consider Meta's official channel (Connections › Official API).

### Step 1: generate the API key (plaintext + hash)

WAHA's authentication is particular: the **container** stores the SHA512 hash of the key; the **app** sends the plaintext on each request. So you need both.

```bash
# 1. Generate a strong random string (in the terminal)
openssl rand -hex 32
# → gives something like: 7a3f9b2c1d4e5f...
```

That is the **plaintext**. Copy it. Now generate its **SHA512 hex hash**:

```bash
# 2. Hash of the plaintext
echo -n "7a3f9b2c1d4e5f..." | shasum -a 512 | awk '{print $1}'
# → gives something like (long, ~128 chars): 9f8e7d6c...
```

> ⚠️ **The #1 mistake:** mixing up plaintext and hash. Remember:
> - The **WAHA container** gets the **HASH** → goes in `WAHA_API_KEY_SHA512`.
> - The **Next.js app** sends the **PLAINTEXT** in the `X-Api-Key` header → goes in `WAHA_API_KEY`.

### Step 2: generate the HMAC secret for the webhook

WAHA signs each webhook with HMAC SHA512. We generate a second secret for that:

```bash
openssl rand -hex 32
# → paste into WAHA_HMAC_SECRET
```

### Step 3: fill in .env.local

```env
# Plaintext the Next app sends in the X-Api-Key header
WAHA_API_KEY=<plaintext-from-step-1>

# SHA512 hash of the plaintext above, used by docker-compose to configure the container
WAHA_API_KEY_SHA512=<hash-from-step-1>

# Webhook HMAC
WAHA_HMAC_SECRET=<plaintext-from-step-2>

# WAHA runs on localhost:3030 (docker-compose mapping, host:3030 → container:3000)
WAHA_API_BASE_URL=http://localhost:3030

# Address WAHA calls back: see Step 4
WAHA_WEBHOOK_BASE_URL=http://host.docker.internal:3000
```

### Step 4: the webhook address

WAHA has to call our app back when a message arrives. It runs in Docker and `pnpm dev`
runs on your computer, so it calls the app through `host.docker.internal`, over the local
network, with no public URL. The global webhook route only answers the internal network:
a public tunnel (ngrok, Cloudflare) gets a 404 there.

The address is set by the `WAHA_HOOK_BASE_URL` variable of `docker-compose.yml`
(default `http://host.docker.internal:3003`). If your `pnpm dev` runs on port 3000, start
WAHA in Step 5 like this:

```bash
WAHA_HOOK_BASE_URL=http://host.docker.internal:3000 docker compose up -d
```

### Step 5: start WAHA

```bash
docker compose up -d
```

Check at <http://localhost:3030/dashboard/> that WAHA answers. To create a session and scan the QR code, see the official docs: <https://waha.devlikeapro.com/docs/overview/quick-start/>.

---

<a id="4-anthropic--vercel-ai-gateway--ia"></a>

## 4. Anthropic + Vercel AI Gateway: AI

**What it is:** the brain of the conversational AI (Claude). We prefer the **Vercel AI Gateway** (automatic fallback between providers, observability, zero data retention), with Anthropic direct as the fallback. **Cost:** pay-per-use.

### Option A: Vercel AI Gateway (recommended)

1. Go to <https://vercel.com> → sign in.
2. In the dashboard → **AI** (side menu) → **Get started with AI Gateway**.
3. Click **Create API Key** → name `medbandhu-dev` → copy the key.

```env
AI_GATEWAY_API_KEY=<gateway-key>
AI_GATEWAY_BASE_URL=https://ai-gateway.vercel.sh/v1
VERCEL_AI_GATEWAY_URL=https://ai-gateway.vercel.sh/v1
```

> 💡 With the Gateway, the code uses strings like `"anthropic/claude-sonnet-4-6"` and the Gateway decides which provider to call. If Anthropic is down, it tries the backup.

### Option B: Anthropic direct (fallback, or if you prefer)

1. Go to <https://console.anthropic.com> → **Sign Up**. 💳
2. Add a payment method.
3. **Settings → API Keys → Create Key** → name `medbandhu-dev` → copy.

```env
ANTHROPIC_API_KEY=sk-ant-api03-...
```

> ⚠️ With both keys empty, the `ai-response-worker` skips with `skip="ai_gateway_key_missing"`: the app starts normally, it just does not answer with AI. Fine in development. In production, set at least one of the two.

---

<a id="5-openai-ou-openrouter--embeddings-do-rag"></a>

## 5. OpenAI or OpenRouter: knowledge base embeddings

**Only have an Anthropic key?** It covers the conversation and the knowledge base in **Direct reading**, with no key from this section. What is left out is **Search by subject** (the default mode) and listening to the customer's audio messages.

- **Direct reading:** the agent reads the questions and answers, the pasted text and the stored file with the same key as the conversation, without preparing the material. To turn it on: **AI → Agents**, open the agent, tick the material and choose direct reading as the way it consults that material. Past conversations and the store catalog exist only in the index, so they still need the embedding key.
- **Search by subject:** needs an embedding key, as described below.

The knowledge base uses `openai/text-embedding-3-small` with 1536 dimensions to index and search. The key can come from OpenAI or OpenRouter; do not change the model on one side only, or the agent will stop finding the material.

Add the key in **AI → Credentials** or in the knowledge base itself, choosing the provider. You can also set `OPENAI_API_KEY` or `OPENROUTER_API_KEY` in the installation. OpenAI comes first: the OpenRouter key is only used when there is no OpenAI key (the organization's or the installation's) and no AI gateway configured. Between two OpenRouter keys, the organization's wins.

**Customer audio.** The OpenAI key is the most common path, but not the only one. The system uses the first of these that is available:

1. The service chosen in **AI → Providers**, at the point for hearing the customer's audio: ElevenLabs (Scribe) or an OpenAI-compatible service, with the organization's key.
2. The installation's transcription service (`TRANSCRIPTION_API_KEY` and `TRANSCRIPTION_BASE_URL` in `.env`).
3. The OpenAI key, the organization's or the installation's.
4. OpenRouter, when it is the conversation's provider.
5. The conversation model itself, when it accepts audio (for example, Gemini).

Anthropic models do not hear audio: with the conversation connected directly to Anthropic, you need one of the first three. The card on that screen shows which path is in use.

---

<a id="6-sentry--monitoramento-de-erros"></a>

## 6. Sentry: error monitoring

**What it is:** captures errors, stack traces and performance. Without it, you only learn that the app broke when the customer complains. **Free tier:** 5k errors/month, 10k performance units/month.

1. Go to <https://sentry.io> → **Sign up** with GitHub. 💳
2. Create a workspace (or use the personal one) → **Create Project**.
   - **Platform:** `Next.js`
   - **Alert frequency:** "Alert me on every new issue"
   - **Project name:** `medbandhu-dev`
3. After creating it, Sentry shows the **DSN** on a quickstart screen. It is a URL like `https://abc123@o456.ingest.sentry.io/789`.
4. If you closed the screen: **Project Settings → Client Keys (DSN)** → copy the public "DSN".

```env
SENTRY_DSN=https://abc123@o456.ingest.sentry.io/789
```

> 💡 The DSN is "public enough" and may go to the client. Keep it as a server variable by default.

---

<a id="7-e-mail-transacional--smtp-ou-resend"></a>

## 7. Transactional email: SMTP **or** Resend

**What it is:** how team invites, privacy exports, SLA alarms and similar messages are sent.
There are **two** ways: you choose ONE, and neither is required for the app to start.

| | **SMTP** (your own server) | **Resend** (external service) |
|---|---|---|
| when to choose | you already have an email server, or do not want an account with another service | you want to start fast without touching an email server |
| where to configure | **Admin › Email** screen, or `SMTP_*` in `.env` | the two `RESEND_*` keys in `.env` |
| cost | your server's | free tier of 3k emails/month, 100/day |

**How the system chooses:** if SMTP is configured (server address **and** sender), it is used;
if not, Resend is used. The decision is by configuration, not by failure: the system does not try
one and fall back to the other, so the same invite is not sent twice. The rule lives in
`lib/email/roteador.ts`.

**With neither**, the app starts normally: the invite shows the acceptance link on screen
(copy it and send it as you like) and the privacy export stays pending review.

---

### 7a. SMTP: through your own server

On screen, which is the recommended way: open **Admin › Email** (you must be the owner of the
installation), fill in the fields, use **Test connection** and save. The password is stored
encrypted and the screen never shows it again.

In `.env`, to set up a VPS without opening the interface:

```env
SMTP_HOST=smtp.yourdomain.com
SMTP_PORT=587
SMTP_SECURITY=starttls
SMTP_USERNAME=no-reply@yourdomain.com
SMTP_PASSWORD=...
SMTP_FROM_EMAIL=no-reply@yourdomain.com
SMTP_FROM_NAME=My Clinic
```

> 💡 Port **587** with `starttls`, or **465** with `tls`. `SMTP_HOST` takes only the
> address: no `smtp://` in front and no `:port` at the end.
>
> ℹ️ What is saved on screen **overrides** `.env`.

---

### 7b. Resend: through the external service

**What it is:** an email sending service, used for magic links, password reset, privacy exports and notifications. **Free tier:** 3k emails/month, 100/day.

1. Go to <https://resend.com> → **Sign up** with GitHub.
2. **API Keys → Create API Key**:
   - **Name:** `medbandhu-dev`
   - **Permission:** `Sending access` (not `Full access`).
   - **Domain:** `All domains` in development; in production, limit it to the verified domain.
3. Copy the key (it starts with `re_...`). **It is shown only once.**

```env
RESEND_API_KEY=re_...
RESEND_FROM_EMAIL=onboarding@resend.dev
```

> 💡 `onboarding@resend.dev` is shared and works on the free plan for tests. In production, **verify your own domain** in Resend (SPF + DKIM DNS records) and use `noreply@yourdomain.com`.
>
> ℹ️ Without Resend, the app starts normally and just does a `console.log` instead of sending real emails.

---

<a id="8-nuvemshop--integração-e-commerce"></a>

## 8. Nuvemshop: e-commerce integration

> ℹ️ **Skip this for a clinic in India.** Nuvemshop is a Brazilian e-commerce platform. With these variables empty, the screen shows that the integration is not configured and the rest of the app works.

**What it does:** the OAuth integration imports orders and customers and indexes the products in the agent's knowledge base (`/app/ai/knowledge/sources`). The products do **not** appear in CRM › Products: that screen reads `catalog_products`, which only receives manual entries or a spreadsheet. The integration screen shows the state of that source, with a shortcut to prepare it again.

### Step by step

1. Go to <https://partners.tiendanube.com/> → **Sign up** as a partner (free).
2. In the partner dashboard → **Apps → Create new app**.
   - **App name:** anything.
   - **Redirect URI:** `https://<your-ngrok-url>.ngrok-free.app/api/v1/integrations/nuvemshop/callback` (this callback needs a public URL: install [ngrok](https://ngrok.com), run `ngrok http 3000` and use the `https://` URL it shows).
   - **Scopes:** tick everything related to `read_orders`, `read_customers`, `read_products`, `write_orders`.
3. After creating it, the app screen shows:

| Field in the portal | Variable in `.env.local` |
|---|---|
| **App ID** (in the URL: `partners.tiendanube.com/apps/12345`) | `NUVEMSHOP_APP_ID` (= `12345`) |
| **Client ID** | `NUVEMSHOP_CLIENT_ID` |
| **Client Secret** (click to show) | `NUVEMSHOP_CLIENT_SECRET` |

```env
NUVEMSHOP_APP_ID=12345
NUVEMSHOP_CLIENT_ID=...
NUVEMSHOP_CLIENT_SECRET=...
```

4. Also set the app's public URL:

```env
NEXT_PUBLIC_APP_URL=https://<your-ngrok-url>.ngrok-free.app
```

The OAuth callback URL must match the registered `Redirect URI` **exactly**, including `https`, with no trailing slash.

---

<a id="9-chaves-geradas-localmente--encryption--secrets"></a>

## 9. Keys generated locally: encryption + secrets

You **generate these yourself**: no dashboard, no login. They are random strings used for internal encryption and app secrets.

```bash
# Run it 6 times and paste each output into a different variable
openssl rand -hex 32
```

Put them in these variables:

```env
# Bearer secret for the /api/v1/cron/* endpoints (DIFFERENT from the service role key)
INTERNAL_SECRET=<output-1>

# Encryption of the contact's ID number
CPF_ENCRYPTION_KEY=<output-2>

# Encryption of Nuvemshop OAuth tokens
NUVEMSHOP_OAUTH_ENCRYPTION_KEY=<output-3>

# Encryption of BYO-WAHA credentials (customer running their own WAHA)
WAHA_BYO_ENCRYPTION_KEY=<output-4>

# HMAC of the impersonate cookie (super-admin), at least 32 chars
IMPERSONATE_COOKIE_SECRET=<output-5>

# Signature of privacy export URLs
LGPD_SIGNING_KEY=<output-6>
```

> ⚠️ **NEVER reuse** the same string in production. Each one encrypts something different, so that one leak has limited damage.
>
> ⚠️ **NEVER change `CPF_ENCRYPTION_KEY` or `NUVEMSHOP_OAUTH_ENCRYPTION_KEY` once you have production data**: what was saved can no longer be decrypted. Changing these keys requires a re-encryption migration.
>
> ⚠️ **The CPF key has to reach the DATABASE** (CPF is the Brazilian ID number): `encrypt_cpf`/`decrypt_cpf`
> (migration 0597) read `private.app_secrets`, row `cpf_key`. `install.sh`/`update.sh` add it
> automatically; on an installation built by hand:
>
> ```sql
> insert into private.app_secrets (name, value)
> values ('cpf_key', '<value of CPF_ENCRYPTION_KEY>')
> on conflict (name) do update set value = excluded.value, updated_at = now();
> ```
>
> Without this row, a contact with a CPF is saved **without the CPF** (#2522).

### Other optional variables

```env
# Data protection officer: used as reply-to in data request emails
LGPD_DPO_EMAIL=dpo@yourdomain.com

# Validity of privacy export links (default 72h)
LGPD_EXPORT_EXPIRES_HOURS=72

# Canonical URLs (usually localhost in development; your domain in production)
NEXT_PUBLIC_APP_URL=http://localhost:3000
NEXT_PUBLIC_ADMIN_URL=http://localhost:3000

# Workers: how often the worker runs the event_log handlers. Empty = the
# defaults (2s with work, 10s idle, 50 per batch).
EVENT_LOG_DRAIN_INTERVAL_MS=2000
EVENT_LOG_DRAIN_IDLE_INTERVAL_MS=10000
EVENT_LOG_DRAIN_IDLE_MAX_INTERVAL_MS=30000
EVENT_LOG_DRAIN_STALE_SWEEP_MS=60000
EVENT_LOG_DRAIN_BATCH_SIZE=50
```

---

<a id="verificação-final"></a>

## Final check

After filling in everything:

```bash
# 1. Type-check
pnpm typecheck

# 2. Start the app
pnpm dev

# 3. In another terminal, call the health check
curl http://localhost:3000/api/v1/health
```

The answer should look like this:

```json
{
  "data": {
    "supabase": "ok",
    "redis": "ok",
    "waha": "ok"
  }
}
```

If a service shows `"degraded"` or `"down"`, look at the `pnpm dev` terminal: it is usually a missing variable or a typo in the value.

---

## Troubleshooting

### `Variáveis de ambiente inválidas` at startup
This means "invalid environment variables". Zod (`lib/env.ts`) validates at startup. The error list below that line names the variable that is missing or badly formatted.

### `Error: supabaseUrl is required`
`NEXT_PUBLIC_SUPABASE_URL` is empty or has a stray space or quote. The line must be exactly `NEXT_PUBLIC_SUPABASE_URL=https://abc.supabase.co` (no quotes, no space before `=`).

### `Invalid JWT` when calling Supabase
The `anon key` or `service role key` was cut when pasting. Supabase JWTs are long (~200 chars). Go back to the dashboard and use the **Copy** button instead of selecting by hand.

### WAHA returns 401 `Unauthorized`
You probably put the **hash** in `WAHA_API_KEY` instead of the **plaintext**. The app sends what is in `.env.local`; the WAHA container is the one with the hash (in `WAHA_API_KEY_SHA512`). Redo WAHA step 1.

### WAHA webhook does not arrive
- Does the `WAHA_HOOK_BASE_URL` you started WAHA with point to the `pnpm dev` port? (see WAHA Step 4).
- Did you restart `pnpm dev` after changing `.env.local`? Environment variables are read at startup.
- Check the container logs: `docker logs deskcomm-waha`.

### Port 3000 already in use
Another process is using it. Stop it with `lsof -ti:3000 | xargs kill -9` (macOS/Linux) or run Next on another port: `pnpm dev -- -p 3001` (and start WAHA with `WAHA_HOOK_BASE_URL` pointing to the new port).

### `RESEND_API_KEY is undefined` (but the app starts)
Expected in development if you configured **neither** email path (SMTP or Resend). Emails go to `console.log`.

### The database schema does not apply
Check that you are logged in: `supabase login` opens the browser to authorize. Then run `supabase link --project-ref <ref>` again.

### Forgot the Supabase database password
**Project Settings → Database → Reset database password**. This invalidates existing connections.

### Docker compose does not start WAHA
- Is Docker Desktop running?
- On a Mac M1/M2/M3, `platform: linux/amd64` in docker-compose may show a warning. That is normal; it runs slower through emulation.

---

<a id="próximos-passos"></a>

## Next steps

With everything `ok` in `/api/v1/health`:

1. Create test users with `pnpm tsx scripts/seed-e2e-credentials.ts`, which writes `.e2e-creds.json` with admin/manager/agent.
2. Read [`README.md`](../README.md).
3. Read [`CLAUDE.md`](../CLAUDE.md) for the project's conventions (in Portuguese).
4. See [`tasks/todo.md`](../tasks/todo.md) for the original project's backlog (in Portuguese).
