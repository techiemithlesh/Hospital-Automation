# Medbandhu: server install kit

This kit installs the CRM on a VPS. It comes from the open-source project DeskcommCRM, where it was
made for the HostGator hosting company, which is why the folder has that name. It runs on any
**x86_64/amd64 or ARM64/aarch64** VPS with Docker.

> ⚠️ **Read this before installing for a client.** The app image that `install.sh` and `update.sh`
> download by default (`ghcr.io/melgarafael/...`) is the **original DeskcommCRM**, published by its
> authors. It does **not** contain the Medbandhu changes: name, India phone numbers, ₹, Indian time
> zone, or the English added here. Setting `DESKCOMM_BUILD_LOCAL=1` is not enough, because the kit
> only builds when the download fails. Before the first client install, Medbandhu needs its own
> published images (or a build step on the server). The same applies to the **Update now** button on
> screen: do not use it until then.

> **No server yet?** `comecar.sh` runs **on your own computer** and explains what to buy. It was
> written for HostGator Brazil and its messages are in Portuguese. In short: 2 vCPU and 4 GB of RAM,
> in a data center close to your users (for India, Mumbai or Bangalore).

> **Does your VPS already come with a reverse proxy** on ports 80/443 (Hostinger, Coolify, Dokploy,
> CapRover)? The installer **detects it** and publishes the CRM through it instead of starting its own
> Caddy. See [VPS with its own proxy](#vps-with-its-own-proxy-hostinger-coolify-dokploy).

## 🤖 Easy path: let a code assistant do it

1. Get a VPS and connect to it by SSH.
2. Clone **your** copy of the repository and open the folder in Claude Code, Codex, Cursor, OpenCode or
   Antigravity on the VPS.
3. Say: *"install this CRM for me, in English"*. The `deskcomm-instalar` guide (in Portuguese, but the
   assistant reads it) creates the database, generates the passwords, starts the CRM and helps you
   connect WhatsApp.

## ⚙️ Manual path: one command

On the VPS:

```bash
bash install.sh
```

The first question is the installation language; Enter chooses English.

> **VPS without Docker?** If the installer does not find Docker, it **asks** first and installs it from
> `get.docker.com`, Docker's official installer, which runs as root. With `--yes` it goes ahead without
> asking. To install it yourself, answer `n` and run `curl -fsSL https://get.docker.com | sh` first.

The installer asks for what it needs (domain, Supabase keys, AI provider, admin email and password;
the AI key can wait), generates the rest and starts everything.

> Non-interactive mode: copy `.env.hostgator.example` (from the repository) to `.env`,
> fill it in and run `bash install.sh --yes`.

## Create the Supabase project automatically (optional)

Creating the project in the browser and copying the 4 credentials is the slowest step of the
install, and the easiest to get wrong (the *Direct connection* is IPv6-only and does not connect from
an IPv4 VPS). You can skip it:

```bash
export SUPABASE_ACCESS_TOKEN=sbp_...        # supabase.com/dashboard/account/tokens
bash install.sh                             # creates the project and continues the install
```

`install.sh` calls the setup by itself when it finds the token and the credentials are still empty.
In this edition it creates the project in Mumbai (`ap-south-1`) unless you set `SUPABASE_REGION`.
To create only the project, without installing:

```bash
bash supabase-provision.sh "Project Name" ap-south-1 >> .env
```

The second argument (or `SUPABASE_REGION`) is the project's region: use the one **closest to the VPS**.
It **cannot be changed** after the project is created.

The script creates the project, **waits for the database to become `ACTIVE_HEALTHY`**, fetches the keys
and **finds the pooler host by testing a real connection**. It prints the 4 lines ready for `.env`.

⚠️ **The token is a master key**: it gives access to every project in the account. It is read from the
environment and never written to disk. When installing for a client, use the CLIENT'S token, or run the
script on your machine and take only the 4 credentials to their server.

⚠️ **Free plan: 2 projects per user**, counted across all organizations where they are Owner/Admin.
You cannot host several clients in one free account.

## What you need first

| Item | Where to get it |
|---|---|
| VPS (Docker) | Any VPS host. If yours already has its own proxy on ports 80/443, [see here](#vps-with-its-own-proxy-hostinger-coolify-dokploy) |
| Domain | Any domain registrar (point an A record to the VPS IP) |
| Database | Free account at [supabase.com](https://supabase.com) (3 keys + connection string) |
| AI | A key from [Anthropic](https://console.anthropic.com), OpenAI or OpenRouter. Optional: you can install without it and add it later on screen (AI › Credentials) |
| WhatsApp | Your number, connected by QR code during onboarding, or Meta's official channel |
| Supabase token (optional) | [supabase.com/dashboard/account/tokens](https://supabase.com/dashboard/account/tokens). With it the installer sets up the links in access emails. **It is not saved:** it is used once |

> **Without this token, one step is manual, and it matters.** The "forgot my password", sign-up
> confirmation and invite emails use the address set in **Authentication → URL Configuration** of
> your Supabase project. It starts as `http://localhost:3000`, so the link arrives broken for
> everyone and nobody can reset their own password.
>
> If you skip the token, the installer ends by telling you exactly what to fill in, with your domain
> already written. To do it now:
>
> - **Site URL:** `https://YOUR_DOMAIN`
> - **Redirect URLs:** `https://YOUR_DOMAIN/auth/confirm`

## VPS requirements

- **x86_64/amd64 or ARM64/aarch64.** The original project's images are published for `linux/amd64` and
  `linux/arm64`; the installer picks WAHA's official ARM64 NOWEB variant. Self-hosted Supabase on the
  same VPS also works on ARM64: the upstream version pinned by the kit (`self-hosted/v0.8.1`) and the
  images of its 11 services have `linux/arm64` manifests. The pre-flight check finds and tests the
  whole list again on each install. For Oracle Ampere A1, follow the
  [ARM64 runbook](../docs/runbooks/oracle-arm64.md) (in Portuguese).
- **4 GB of RAM recommended** (8 GB with Supabase on the same VPS). The stack STARTS with 2 GB, but
  running it is different: there are 7 containers, and WAHA uses ~150 MB per WhatsApp session on top of
  ~300 MB of Node overhead. With 2 GB you are at the limit and need swap. **Building** the images on the
  server needs more memory than running them. See `docs/runbooks/waha-hostgator.md`.
- Ports **80** and **443** open, plus SSH (**22**, or **22022** on HostGator):
  `ufw allow 22,22022,80,443/tcp`.
- Docker + Docker Compose v2: `install.sh` installs Docker if it is missing (see above).

<a id="vps-que-já-vem-com-proxy-próprio-hostinger-coolify-dokploy"></a>

### VPS with its own proxy (Hostinger, Coolify, Dokploy…)

Some hosts deliver the VPS with a **Traefik** already on ports 80/443, giving automatic HTTPS to what
their panel installs. The kit's Caddy wants the same ports and cannot start. `install.sh` (database on
Supabase Cloud) **detects this** and writes `REVERSE_PROXY=traefik` to `.env`; from then on the kit's
scripts include the override that turns Caddy off and publishes the app through the host's Traefik.
When running compose by hand on these installs, use both files:

```bash
docker compose -f docker-compose.prod.yml -f docker-compose.traefik.yml up -d
```

Do not turn off the host's Traefik to free the ports: that breaks its panel. If your Traefik uses names
other than `websecure`/`letsencrypt`, adjust `TRAEFIK_ENTRYPOINT` and `TRAEFIK_CERTRESOLVER` in `.env`.

In one case the installer **asks instead of deciding**: when the host's Traefik runs with
`--network host` (Hostinger does this), Docker shows no published port, so there is no proof that it is
the one serving your domain; it could be an nginx installed on the server. Publishing the CRM behind the
wrong proxy leaves a site that does not answer, so the installer shows what it found and asks you to
confirm. In `bash install.sh --yes` there is nobody to ask: it stops and asks you to set
`REVERSE_PROXY=traefik` in `.env`.

**On single-server (`install-single-server.sh`, database on the same VPS) this detection does not run.**
It writes `REVERSE_PROXY=caddy` to `.env` unless the variable comes from the environment, and then calls
`install.sh --yes`. If you declare nothing, the kit's Caddy starts and fights with the host's Traefik for
ports 80/443. Declare it in the command itself; writing it only in `.env` is not enough, because
single-server rewrites it:

- `REVERSE_PROXY=traefik`: the host's Traefik publishes the site;
- `TRAEFIK_NETWORK=<proxy network>`: with Traefik on its own Docker network (Coolify, Dokploy), the
  network where it reaches the database APIs. Check the name with `docker network ls`. With Traefik on
  `--network host` (Hostinger), leave it out.

The full example, with the database port (`API_GW_HTTP_PORT`) and the proxy's port names, is in
[docs/saas/coolify.md](../docs/saas/coolify.md#passo-5--instalar-o-crm-e-o-banco) (in Portuguese).
Single-server refuses `REVERSE_PROXY=cloudflared`: the Supabase APIs depend on Caddy, and Cloudflare
Tunnel only works with the database on Supabase Cloud.

## Kit scripts

| Script | What it does |
|---|---|
| `install.sh` | Installs everything (safe to run again) |
| `update.sh` | Updates to the new version (see the warning at the top) |
| `backup.sh` | Backs up the database + WhatsApp sessions (`--podar` applies only the retention) |
| `restore.sh` | Restores a backup |
| `reset-password.sh` | Resets a user's password |
| `reset-mfa.sh` | Removes MFA from a locked-out user |
| `change-email.sh` | Changes a user's login email (for the owner created as `admin@<domain>`) |
| `healthcheck.sh` | Diagnoses the services |
| `preflight-upgrade.sh` | Checks a numbered release of a new kit before using the old updater |

`install.sh` speaks English. Parts of the other scripts (`update.sh`, `backup.sh`, `restore.sh`,
`healthcheck.sh`, `install-single-server.sh`) still print Portuguese.

On ARM64, the installer and the updater refuse in advance a release whose four CRM images or WAHA have no
native variant. On single-server they also check the pinned Supabase images. The pre-flight does not prove
voice calls, WhatsApp delivery or data restore: those need a real test.

## Disk space, retention and old images

`update.sh` **checks free space before writing anything** and refuses the update when it does not fit:
nothing is stopped, nothing is downloaded, and the current version stays live. The minimum is the larger of:

- `DESKCOMM_ESPACO_MINIMO_MB` (floor, default **1024**, used only when the images cannot be measured);
- the size of the images in use **plus** that of the last backup, with 20% to spare.

The refusal message gives both numbers and what frees space without deleting data. Three `.env` settings
change this:

| Variable | Default | What for |
|---|---|---|
| `DESKCOMM_ESPACO_MINIMO_MB` | `1024` | floor, in MB, when image size cannot be measured |
| `BACKUP_KEEP` | `14` | how many backups **per type** (db, waha, storage) are kept |
| `DESKCOMM_PODA_IMAGENS` | `1` | `0` turns off the clean-up at the end of the update |

After a **healthy** update, `update.sh` does a careful clean-up: `docker image prune -f` with
`--filter dangling=true --filter until=168h` (only untagged layers older than 7 days) and, one by one, old
versions of **this** product's images. It never removes the current version, the one to go back to
(`.deskcomm-env-antes-do-update`), an image a container uses, a moving channel (`stable`) or third-party
images. If the clean-up fails it is only a warning: the update is already done.

These stay with the **operator**; the kit does not do them:

- `docker image prune -a` (removes the previous version's image, which is the way back) and
  `docker system prune --volumes` (deletes the volume with the WhatsApp session and the database);
- choosing retention by **size** and sending a copy outside the VPS (S3 or another machine);
- increasing the disk. The step by step is in
  [docs/runbooks/remediar-worker-congelado.md](../docs/runbooks/remediar-worker-congelado.md) (in Portuguese).

> ⚠️ **Restoring a backup: `restore.sh` only restores into an EMPTY database.** The `backup.sh` dump is made
> with `--no-owner --no-privileges` and **without `--clean`**: it has no `DROP` or `TRUNCATE`. Before asking
> for confirmation, `restore.sh` counts the tables in `public` and, if the database already has the system's
> tables, **stops with its own message** without changing anything. So today it does **not** put the backup
> over the installation in use (open in the original project's issue #2120).
>
> Before restoring, the kit checks the `.sql.gz` and the `.tgz` snapshots it will use (WhatsApp and, on
> single-server, Storage). If one is corrupted or cut, it stops before changing the database or volumes. This
> does not guarantee that writing will work: if extraction fails later, the command exits with an error and
> says the database was already restored. Check the destination before restarting; running the script again
> does not restore over a filled database. Missing snapshots are optional.
>
> **The system is off during the restore.** The app, worker, scheduler and database API stop first. After the
> data, `restore.sh` **applies `supabase/baseline.sql` again**, which declares the database access rules,
> checks those rules, turns back on what was live and only then shows the "✓ banco restaurado" (database
> restored) message. It takes a few minutes. If the check fails, the sessions and attachments still come back,
> the command exits with an error, everything stays off and the screen shows the `update.sh --force` command
> that checks again and turns the system on by itself. Do not turn anything on by hand before that. Use the
> kit version of the backup or a newer one, never an older one.
>
> **While the check is not complete**, the installers and any move to a version that does not know about it
> stop before changing anything and show how to finish. Restore and update share the same lock: if one is
> running, the other exits without doing anything. If you give up and point `.env` to another database, the CRM
> comes back and the API of the unfinished database stays off, also in later updates, until its check completes.
>
> **Supabase Cloud: turn off the Data API first.** It does not run on your server, so the script cannot turn it
> off. In the Supabase dashboard of the project that will receive the backup, look for "Data API" in the
> settings, turn it off and only then confirm the restore. Turn it on again, with the `public` schema exposed,
> when "✓ banco restaurado" appears or, if the script asks for `update.sh --force`, "✓ banco atualizado"
> (database updated).
>
> The way that works today is to restore into a **new Supabase project where the installer has not run yet**
> (the installer creates the tables, and then restore refuses), and then point the installation to that project
> by changing the Supabase connection and keys in `.env`. The original authors measured the restore part on a
> new Supabase (`rc=0`, 110 tables); the `.env` change was not measured. If you are not sure about this, or your
> Supabase runs on the server itself, **ask for help first**.
>
> `psql` runs **without** `-v ON_ERROR_STOP=1 --single-transaction`. Those flags made restore fail even on an
> **empty database**: the dump carries internal schemas (`auth`, `storage`, `realtime`, `vault`) and extensions
> such as `pg_net` that already exist on a new Supabase. Without a single transaction there is no rollback: after
> a fatal `psql` failure, check the database before repeating.

## Change the owner's login email

On single-server the installer creates the owner as `admin@<your-domain>`, an address it makes up and that is
rarely a real mailbox. While that is the login, "forgot my password" and email notices reach nobody. To change
it, in the VPS terminal, from the repository root:

```bash
bash hostgator-setup-kit/change-email.sh admin@yourdomain.com owner@company.com
```

- The first argument is **today's** login email, the second is the real address. The script finds the account by
  the current address (if it does not find it, it stops without changing anything) and calls the Supabase admin
  API with `email_confirm: true`. It only reports success on a 2xx answer: a Supabase error (for example, the
  address is used by someone else) is shown as an error and **nothing** changes.
- `email_confirm: true` makes the change apply right away. Without it, Supabase would send a confirmation to the
  new address and, on an installation with no SMTP, the change would stay pending forever.
- **The password does not change.** If it was lost too, `bash hostgator-setup-kit/reset-password.sh <new>`.
- **The old address stops working as a login.** Its mailbox no longer gets password recovery or the notices the
  CRM sends to the login address. Invites already sent to the old address stay tied to it.
- If `.runtime/admin-credentials` and `OWNER_EMAIL` in `.env` had the old address, the script updates both.

It works for any user of the installation, not only the owner. It does not need SMTP: you confirm the change
yourself, with the `SUPABASE_SERVICE_ROLE_KEY` from `.env`, in the server terminal.

## Publish another service on the same VPS (issue #2724)

A wiki, a landing page or an n8n on the server where the CRM already runs: **do not edit the `Caddyfile`**. Both
files (the normal one and `Caddyfile.single-server`) end with an extension point, and both compose files mount
the same local folder:

```yaml
- ./caddy-sites:/etc/caddy/sites:ro
```

The `import` path and the bind mount target are the same, and `tests/unit/ponto-de-extensao-do-caddy.test.ts`
fails if either changes alone.

How to do it:

1. Create `caddy-sites/<name>.caddy` in the root of the clone (a new file; do **not** edit
   `caddy-sites/README.caddy`, which is versioned and blocks the update if changed):

   ```
   base.example.com {
   	encode gzip
   	reverse_proxy wiki:80
   }
   ```

2. Start the extra service on the stack's `caddy-sites` network, so the name `wiki` resolves inside the Caddy
   container: `docker run --network <nome-do-projeto>_caddy-sites --memory 512m ...`
   (`docker network ls | grep caddy-sites` shows the network name; `<nome-do-projeto>` is the project name). This network exists only between Caddy and
   the extra services; do **not** use `_internal`, which belongs to the CRM's internal services. `--memory`
   matters: without a limit the new service can take the CRM down with it.

3. Check and reload the proxy, **without restarting it**:

   ```bash
   docker compose -f docker-compose.prod.yml exec caddy caddy validate --config /etc/caddy/Caddyfile
   docker compose -f docker-compose.prod.yml exec caddy caddy reload --config /etc/caddy/Caddyfile
   # single-server: add -f docker-compose.single-server.yml
   ```

   Do not use `restart caddy`: with a wrong file the restarted Caddy does not start, and the CRM goes offline with
   it. `reload` refuses the wrong file, names the line and keeps what was already live.

The `caddy-sites/` folder is in `.gitignore` (only `README.caddy` is versioned). Your files do not appear in
`git status` and **do not get in the way of `update.sh`**, which changes version with `git checkout <tag>`.
Automatic HTTPS, certificates and gzip come for free, with the CRM's `ACME_EMAIL`.

On update, `update.sh` checks the proxy configuration (this folder included) **before** recreating it. If it
refuses one of your files, the old proxy stays live, the CRM keeps answering and the update output shows the
reason, naming `caddy-sites/`.

## Automations and webhooks

`install.sh` (and `update.sh`, on each update) turns on a cron that runs every minute and pulls the queue of
pending events (`/api/v1/cron/event-log-drain`). That is what makes an automation really run on your server (for
example, sending a WhatsApp message when a deal changes stage). **Without this cron, automations stay in the
queue and never run.**

Running `install.sh`/`update.sh` again does not duplicate the cron line. The first time the cron is turned on for
an installation that has existed for a while, the script also marks events pending for more than 7 days as done,
without deleting history, so the first run does not send weeks-old messages.

To test by hand, on the VPS (uses `INTERNAL_SECRET` from your `.env`):

```bash
source .env && curl -s -H "Authorization: Bearer ${INTERNAL_SECRET}" "${NEXT_PUBLIC_APP_URL}/api/v1/cron/event-log-drain"
```

Expected answer: `{"data":{"scanned":N,...}}` (N can be 0 if the queue is empty; what matters is this format, not
an authentication or connection error).

## Supabase CA and verified TLS (issue #829)

Clients that require TLS verification (`sslmode=verify-full`, Node with `rejectUnauthorized: true`) fail with
`SELF_SIGNED_CERT_IN_CHAIN` when connecting to the Supabase pooler: its chain is not in the server's default trust
store. The fix is **never to turn verification off**; declare the official CA with ONE key in `.env`:

```bash
mkdir -p /root/certs
curl -fsSL -o /root/certs/prod-ca-2021.crt \
  https://supabase-downloads.s3-ap-southeast-1.amazonaws.com/prod/ssl/prod-ca-2021.crt
```

```bash
# in the project's .env
SUPABASE_SSL_ROOT_CERT=/root/certs/prod-ca-2021.crt
```

The value is the path **on this machine (host)**, outside the checkout. With the key declared and the file in
place, the kit gives the same CA to the three consumers:

| consumer | how it receives it |
|---|---|
| runtime (`app`, `worker`, `scheduler`) | overlay `docker-compose.supabase-ca.yml`: `:ro` volume + `NODE_EXTRA_CA_CERTS`; the kit's `dc()` adds the overlay only when the CA is ready |
| short-lived Postgres clients (`docker run postgres:17-alpine psql`, `pg_dump`, baseline, backup/restore) | `pg_container()` mounts the file `:ro` and exports `PGSSLROOTCERT` |
| diagnosis | `healthcheck.sh` runs `select 1` with `sslmode=verify-full` + `sslrootcert` |

Check with the kit's diagnosis:

```bash
bash hostgator-setup-kit/healthcheck.sh
```

With the CA it prints a ✓ line about verified database TLS (`sslmode=verify-full`); without it, an "(opcional)"
(optional) line saying `SUPABASE_SSL_ROOT_CERT` is not declared.

It is safe to run many times, no secret goes to the log, and chain and hostname verification stay on. An
installation that does not declare the key behaves as before.

One effect for those who **declare** the CA: in libpq, `PGSSLROOTCERT` pointing to an existing file makes
`sslmode=require` behave like `verify-ca`. In the kit's psql commands, a connection string with `require` then
verifies the chain, and a wrong CA makes those commands fail closed. Without `sslmode` in the string, the libpq
default (`prefer`) applies, which does not verify the certificate.

## Support

Common problems and how to fix them are in [`CLAUDE.md`](CLAUDE.md), section "Quando der problema" ("When something
goes wrong", in Portuguese).
