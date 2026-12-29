# Runbook — Production deploy (VPS)

The normal deploy path **builds nothing on the VPS**: CI publishes the image to GHCR and the VPS
only pulls it. Building locally is an emergency exception, and it has a cost, documented at the end.

---

## 1. The command

```bash
cd /var/www/crm
docker compose -f docker-compose.prod.yml -f docker-compose.traefik.yml --env-file .env up -d app
```

### BOTH `-f` are required. Always.

This trap has already taken a whole production site down (2026-08-05).

The VPS (Hostinger) comes with its **own Traefik** on ports 80/443. `docker-compose.traefik.yml` is
the ONLY place that:

- puts the routing labels on the `app` container (`traefik.http.routers.<project>.rule=Host(...)`,
  with the compose project's name, or `TRAEFIK_ROTA` if it is in `.env`);
- attaches the container to the network Traefik can see (`TRAEFIK_DOCKER_NETWORK`);
- turns off the base compose's `caddy` through a profile (otherwise two processes fight for the same
  port).

Running with only `-f docker-compose.prod.yml` recreates the container **with no labels at all**.
Traefik stops seeing it and the whole domain answers `404 page not found`. That isn't a Next error,
it is Traefik's generic 404. The app is up, healthy and unreachable.

**Behind Coolify's proxy the same fault looks different:** on `https` the domain answers **`503`**
with the body `no available server` (Coolify's "catchall" route), and on `http`, `404`. Measured on
2026-10-07 ([`evidence/2026-10-07-coolify-consumo/`](../../evidence/2026-10-07-coolify-consumo/README.md);
`21b-coolify-503-catchall.txt` has the codes, `47-g3-remocao.txt` the body). Someone looking only for
the `404` concludes that routing is fine.

---

## 2. Checking after the deploy (don't skip)

`healthy` in `docker ps` **doesn't prove the site is reachable**: the healthcheck is an internal TCP
probe and passes even with broken routing. Check both:

```bash
# 1) do the Traefik labels exist?
#    The container's name is <project-folder>-app-1, so ask compose instead of guessing.
#    One -f is enough here: `ps -q` resolves by project + service name, not by file content.
#    The command that needs both is `up -d`.
docker inspect "$(docker compose -f docker-compose.prod.yml ps -q app)" \
  --format '{{.Config.Labels}}' | grep -o 'traefik.enable:[^ ]*'
# expected: traefik.enable:true   (empty = broken routing)

# 2) does the domain answer?
curl -s -o /dev/null -w "%{http_code}\n" https://<DOMAIN>/
# expected: 200 (the public home page; 307 if you already have a session)
# 404      = labels lost, deploy again with both -f
#            (behind Coolify: 503 "no available server"; there it takes THREE -f, see docs/saas/coolify.md)
curl -s -o /dev/null -w '%{http_code}\n' https://<DOMAIN>/app
# expected: 307 (to /login): the sign that the app is answering, and not something else
#           on the domain that would also return 200 at /
```

---

## 3. Full flow (from code to production)

```
commit → push → PR → merge into main → CI publishes the image → VPS pulls it
```

1. **Commit + push** on a feature branch. Work that exists only on the VPS's disk doesn't exist: CI
   can't see it, it is lost if the VPS is rebuilt, and nobody else can see it.
2. **PR and merge into `main`.** `publish-image.yml` runs on a push to `main` (or a `v*` tag) and
   publishes **four** images (`deskcommcrm`, `deskcomm-worker`, `deskcomm-scheduler` and
   `deskcomm-voice-agent`), always in the same version. The heavy build runs on GitHub's runners,
   never on the user's VPS.
3. **Deploy on the VPS.** In a real installation this is `bash hostgator-setup-kit/update.sh`, not an
   `up -d` by hand: it pulls the published tag, re-applies `baseline.sql`, makes a backup first and
   writes the four images to `.env`.

For a new installation on Oracle Ampere A1/Ubuntu (`linux/arm64`), follow
[`oracle-arm64.md`](oracle-arm64.md). The workflow publishes the AMD64/ARM64 indexes; on an ARM64 VPS,
`install.sh` and `update.sh` check the platform of the numbered release and the effective WAHA
**before** any lasting change (on AMD64 the path is as before). Single-server mode also checks each
image of the pinned Supabase ref. Pushing to a branch or updating GitHub **does not update the VPS by
itself**: updating is explicit.

### First upgrade of an installation with an old kit (ARM64)

An old `update.sh` may sync Supabase and write cron **before** downloading the new kit. For the first
transition, run the read-only check from a separate clone of the **same origin/fork** and the **same
numbered version** that will be installed. Replace `vX.Y.Z` with the published release and
`/var/www/crm` with the installation's real folder; don't use `stable` or `latest`:

```bash
CHECK_DIR="$(mktemp -d)"
git clone --depth 1 --branch vX.Y.Z https://github.com/melgarafael/DeskcommCRM.git "$CHECK_DIR"
bash "$CHECK_DIR/hostgator-setup-kit/preflight-upgrade.sh" \
  --installation /var/www/crm --to vX.Y.Z
cd /var/www/crm
bash hostgator-setup-kit/update.sh --to vX.Y.Z
```

If the check fails, **don't run** the old updater. It checks the CRM's four images and the effective
`WAHA_IMAGE` for the VPS's architecture without changing `.env`, volumes, containers or database. An
incompatible custom/Plus WAHA needs a suitable image chosen by the operator; the kit doesn't replace
it. After the first transition, the new `update.sh` does this check before the backup, the checkout
and the Supabase update (the agent's cron and GoTrue's sign-up mode still come before the version
decision, as always). The updater's backup is still necessary: a green check isn't a backup and
doesn't guarantee automatic database rollback.

> **`latest` isn't the latest release.** It is published from the default branch, so it follows the
> **tip of `main`**: code not released yet. For the latest release use `stable`; to run a client's
> installation use the version number. See [`../doctrine/packaging.md`](../doctrine/packaging.md).

---

## 4. Exception: image built on the VPS

Only when something must be validated in production **before** the official image exists (for example,
CI still running and a bug blocking the user).

```bash
APP_IMAGE=deskcomm-app:local docker compose \
  -f docker-compose.prod.yml -f docker-compose.build.yml --env-file .env build app

APP_IMAGE=deskcomm-app:local APP_PULL_POLICY=never docker compose \
  -f docker-compose.prod.yml -f docker-compose.traefik.yml --env-file .env up -d app
```

`docker-compose.build.yml` also covers `worker` and `scheduler`: replace `app` with the service you
need to build. They have `build:` in the production compose itself (which is what lets the
installation survive a registry outage), but the override is what brings `pull_policy: never`; without
it `up -d` fetches the published image again.

**This is debt, not a parallel path.** The image exists only on that VPS's disk: it isn't in the
registry or in git, and any `docker compose up -d` without `APP_PULL_POLICY=never` replaces it with the
one from GHCR, silently and with no error, undoing what you just deployed.

Requirements: >= 4 GB of RAM **or** swap (measured: ~4 min on a 3.8 GB VPS with 4 GB of swap). That is
the requirement of **this exception path**, not of normal operation. The rule for operation is
different and has three parts; **two are measured and one is inherited**:

| part                                                         | state                                                       | how to check                                                           |
| ------------------------------------------------------------ | ----------------------------------------------------------- | ---------------------------------------------------------------------- |
| 7 containers                                                 | **measured**                                                | `docker compose -f docker-compose.prod.yml config --services \| wc -l` |
| `mem_limit` adding up to 2560m (app 768 + worker 512 + waha 1280) | **measured**                                           | `grep -n 'mem_limit' docker-compose.prod.yml`                          |
| ~150 MB per WhatsApp number                                  | **inherited from WAHA**, never measured in this project     | `docker stats --no-stream` on your VPS                                 |

The third number comes from `docs/research/reference-synthesis.md` (notes on the WAHA course, 2026-05),
not from a measurement of the project. A single measurement in the original project's production
(2026-08-14, **one** paired session, VPS shared with other stacks) gave **304.5 MiB for the whole `waha`
container**, against a `mem_limit` of 1280 MiB. One point can't separate the base from the session.

**None of this changes the recommended size.** What supports the 4 GB is the sum of the running stack,
not WAHA alone, and the slack exists precisely because the per-session part isn't known accurately.

When you finish, close the cycle: merge into `main` and put the VPS back on the official image.

---

## 5. Behind NAT — Cloudflare Tunnel

When the VPS is behind NAT (or CGNAT, or a network that blocks incoming traffic), **nothing publishes
80/443** and Caddy never gets a Let's Encrypt certificate. The way out is Cloudflare Tunnel: the
`cloudflared` container opens an outgoing connection to Cloudflare's edge, and the edge serves the
domain. No incoming port is needed.

The command takes the tunnel override (Caddy is turned off through a profile):

```bash
docker compose -f docker-compose.prod.yml -f docker-compose.cloudflared.yml --env-file .env up -d
```

The kit does this by itself when `.env` says `REVERSE_PROXY=cloudflared`, also in `update.sh`. The
tunnel's configuration **isn't in the repo**: it is managed in the dashboard (Zero Trust > Networks >
Tunnels). `.env` keeps only the token:

```env
REVERSE_PROXY=cloudflared
CLOUDFLARE_TUNNEL_TOKEN=<tunnel token>
```

Steps in the dashboard:

1. create the tunnel and copy the token to `CLOUDFLARE_TUNNEL_TOKEN`;
2. in **Public Hostnames**, point the domain to the service `http://app:3000` (the name `app`, **not**
   `https` and **not** the host's IP: TLS ends at Cloudflare);
3. point `DOMAIN`, `NEXT_PUBLIC_APP_URL` and `NEXT_PUBLIC_ADMIN_URL` to that same hostname
   (`https://…`) and list it in the Supabase Auth redirects;
4. (optional) also block `/api/v1/webhooks/waha` in the WAF (`Security > WAF > Custom rules`). In this
   mode Caddy's 403 doesn't exist; the app itself refuses what arrives through the edge. See
   `docs/threat-model.md` §1.1.

Notes:

- **Single-server (self-hosted Supabase) isn't supported.** The installer refuses
  `REVERSE_PROXY=cloudflared` in that mode: the Supabase APIs depend on Caddy.
- Cloudflare's edge cuts HTTP above ~100s (504/524). The WAHA webhook is internal and doesn't go
  through the tunnel.
- **Tunnel "degraded" with fewer than 4 connections, and the log full of `failed to dial to edge with
  quic`:** the VPS provider drops outgoing UDP (port 7844). `cloudflared` tries QUIC first and only then
  falls back to `http2`, and each dropped connection leaves minutes without a spare. To confirm, see
  which protocol the connections registered with:
  `docker compose -f docker-compose.prod.yml -f docker-compose.cloudflared.yml --env-file .env
logs cloudflared | grep -oE "protocol=[a-z0-9]+" | sort | uniq -c`. If only `http2` appears, put
  `CLOUDFLARED_PROTOCOL=http2` in `.env` and recreate the tunnel (`… up -d cloudflared`). When absent,
  `auto` applies (the `cloudflared` default). **The value is lowercase and only accepts `auto`, `http2`
  or `quic`:** anything else (`HTTP2`, `h2`) makes `cloudflared` exit and restart in a loop, and the
  domain goes offline. After changing it, confirm that new connections come with `protocol=http2` and
  that `failed to dial ... quic` is gone from the log.
- Check: `docker compose -f docker-compose.prod.yml -f docker-compose.cloudflared.yml
--env-file .env config --services` must list `cloudflared` and **not** list `caddy`.

## Recovering an attempt from the screen

The force button is only offered after a failure, when the running agent announces support and confirms
a recent official installation. It records a restricted request, not a command from the browser. The
request reaches the next heartbeat and makes the kit re-apply the version of that attempt, even when the
tag is already on disk, with the backup and checks kept.

Confirming the version isn't the same as a proven voice call. The voice healthcheck measures only the
internal AudioSocket listener. An old container without that definition needs the newly published image
through the normal update path. Installations that already use voice keep the `telefonia` profile; those
without voice don't turn it on to satisfy the confirmation. A missing, different or customised image keeps
the explanation and asks for a check, without promising a run the host will refuse.

The flow and the limits of the proof are in
[`forca-atualizacao-host.md`](../testing/forca-atualizacao-host.md).
