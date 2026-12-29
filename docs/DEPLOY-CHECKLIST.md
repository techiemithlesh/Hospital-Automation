# Deploy checklist

This project has had **two deploy destinations with different databases**, and mixing them up caused
an incident, which is why the distinction is still written here. Today there is **one** live
procedure: section A. Section B is a record and has no boxes to tick.

| Destination | What it is | Database |
|---|---|---|
| **A. Self-hosted VPS** | **the product**: what the client gets | Supabase cloud provisioned by `install.sh` |
| **B. Vercel** | the original maintainer's environment, **frozen on 2026-09-17**: the project was unlinked from GitHub and no push publishes new code there | another Supabase project |

> This file went without review from 2026-04-28 to 2026-08-13. It was written **two months before the
> Dockerfile existed**, covered only Vercel and said to apply `supabase/migrations/`, which isn't the
> path of any self-hoster (the kit applies **only** `supabase/baseline.sql`).

---

## A. Self-hosted VPS — releasing a version

The full procedure is in [`doctrine/packaging.md`](doctrine/packaging.md), in its release checklist
section. The checkable summary:

**Before tagging**

- [ ] `CHANGELOG.md` has the version's section, saying what changes **for those who already installed**
- [ ] No new variable is required without a default (`git diff` on `.env.example` and `lib/env.ts`)
- [ ] A schema change went out as a **triple**: `supabase/migrations/` + an idempotent appendix in
      `supabase/baseline.sql` + a `-- manifest:` line in the header of the `.sql`. **The kit applies
      only the baseline**; what doesn't get there reaches no one

      Schema before code, not the other way round: on 2026-08-04 the maintainer's environment got code
      ahead of the database and the inbox returned 500 (`42703`). The build passes; it is the user who
      finds out, on the screen.
- [ ] `pnpm test:db` green locally (applies the baseline as install **and** update on a clean Postgres)
- [ ] `pnpm test:shell` green (the only gate that exercises the kit)
- [ ] The version number was never published: `git tag --list 'vX.Y.Z'` empty **and**
      `ghcr_status deskcommcrm X.Y.Z` → **404**

      Use the `ghcr_status` function from [`doctrine/packaging.md`](doctrine/packaging.md). **Don't use
      plain `curl` on GHCR**: it answers `401`, and an error body doesn't contain the version you are
      looking for, so this item would approve anything, including a version already published.

**Publish**

- [ ] `git tag vX.Y.Z && git push origin vX.Y.Z` from a commit on `main`
- [ ] `gh run list --workflow=publish-image.yml --limit 3` → green
- [ ] The **three** images exist in the version: `deskcommcrm`, `deskcomm-worker`, `deskcomm-scheduler`
- [ ] `gh release create vX.Y.Z` with the CHANGELOG notes
- [ ] **After the release**, `stable` and `X.Y.Z` are the same digest in the three images. In this
      order and not before: in v1.3.0 the check ran before `gh release create`, passed, and the
      release itself republished the version on top of it: green at 19:53, different at 19:58.

**Prove it (needs a VPS, and isn't optional)**

- [ ] Rehearse the update on a **real installation that isn't fresh**: `update.sh` from the previous
      version, without editing any file by hand
- [ ] `GET /api/v1/health` answers `version: "X.Y.Z"` after the update
- [ ] `/` answers **200** (the public home page) and `/app` answers **307** (redirects to login), not
      404. A 404 with a `healthy` container means lost routing labels (see `runbooks/deploy.md`)
- [ ] Manual smoke test on the screen: login with MFA, create a lead, receive and send a WhatsApp
      message, see the entry in the audit log, open the kanban

**Rollback**

- [ ] The previous version is written down (it is one line in `.env`: `APP_IMAGE`)
- [ ] There is a database backup from before the update (`backup.sh` runs by itself in `update.sh`)
- [ ] The migration is forward-only, with a documented hot-fix path

---

## B. Vercel — the original maintainer's environment, frozen on 2026-09-17

> The CRM project on Vercel was unlinked from GitHub: pushes and PRs no longer create deploys.
> **Nothing below is actionable**: it is a record of what that environment needed. The live
> destination is section A.

- The Vercel project's envs mirror `.env.local`
- `SENTRY_DSN` set; `SENTRY_AUTH_TOKEN` configured for sourcemap upload
- `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`
- `WAHA_*` (URL, api key in plaintext on the client, SHA512 hash on the server)
- `UPSTASH_REDIS_REST_URL`, `UPSTASH_REDIS_REST_TOKEN`
- `INTERNAL_SECRET` (rotated at least once)
- Migrations applied to that database, because that deploy never applied any. **Don't apply them**:
  the code that would read them no longer moves. The lesson is in section A, in the schema triple
  item, and is just as true on the VPS
- RLS checked on tenant-aware tables (cross-tenant smoke test)
- A Sentry test event captured in production
- `pnpm typecheck`, `pnpm lint`, `pnpm test:unit` clean on the release commit
- LCP/CLS/INP within budget (Vercel Analytics RUM)

---

Reference: [`stories/epics/EPIC-12-hardening.md`](stories/epics/EPIC-12-hardening.md) §S-12.10.
