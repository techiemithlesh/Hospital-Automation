# Runbook — Rotating the AES key (`AI_CRED_AES_KEY`)

Applies to `ai_provider_credentials.api_key_encrypted` (AES-256-GCM encryption).
The plaintext of the client's own AI key **never** leaves the encrypted database after the creation
POST. What we rotate here is the **master key** that encrypts those keys.

## When to rotate
- `AI_CRED_AES_KEY` may have been exposed (leaked env var, leaked logs).
- Yearly rotation policy (default).
- Someone with access to the installation's `.env` leaves the team.

## What you need
- Access to the installation's `.env` and the ability to recreate the CRM's containers.
- Direct `psql` or Supabase Studio with the service role.
- A short maintenance window (≤5 min) or the online strategy (described below).

## Online strategy (zero downtime)
The migration would add `api_key_encrypted_v2`, `api_key_iv_v2`, `api_key_tag_v2` and a
`key_version smallint` field. The runtime tries v2 first and falls back to v1 when it is null. A job
fills in the rest by decrypting with the old key and encrypting with the new one.

> This structure is **not implemented yet**. For now, the strategy below covers the emergency case.

## Offline strategy (short maintenance, for emergencies)

1. Take the app down during the window by stopping the CRM's containers. **There is no maintenance
   switch in the code:** the page `app/503/page.tsx` exists and is public
   (`lib/auth/public-paths.ts`), but nothing in the repository puts the installation on it.
2. Generate the new key locally: `openssl rand -base64 32` → `NEW_AES_KEY`.
3. Keep the old one at hand as `OLD_AES_KEY`.
4. Run the rotation script (to be written at `scripts/rotate-ai-cred-aes-key.ts`; it **doesn't exist
   yet**):
   ```bash
   AI_CRED_AES_KEY_OLD=$OLD_AES_KEY \
   AI_CRED_AES_KEY=$NEW_AES_KEY \
   pnpm tsx scripts/rotate-ai-cred-aes-key.ts
   ```
   The script should:
   - SELECT id, provider, label, api_key_encrypted, api_key_iv, api_key_tag
   - Decrypt with `OLD`
   - Encrypt with `NEW`
   - UPDATE ai_provider_credentials SET ... WHERE id = $1
5. Update `AI_CRED_AES_KEY` in the installation's `.env` and recreate the containers. Env vars are
   read at boot, so editing the file alone changes nothing. `bash hostgator-setup-kit/update.sh`
   recreates everything, because it runs `up -d` without naming a service; by hand, the command (and
   the trap of the **two** `-f` on a host with its own reverse proxy) is in [`deploy.md`](deploy.md).
6. Start the CRM's containers again.
7. Delete `AI_CRED_AES_KEY_OLD` from anywhere it was stored.

## Check after rotating
- `GET /api/v1/ai/credentials` returns the normal list (doesn't decrypt anything).
- `POST /api/v1/ai/credentials/<id>/revalidate` returns 200 and a recent `validated_at`.
- The agent runtime can complete 1 full run.

## Ongoing hardening

- Sentry's `beforeSend` must strip sensitive fields: `api_key`, `Authorization`, `x-api-key`,
  `AI_CRED_AES_KEY`. Check the Sentry init and add a regex if any is missing.
- In code review, reject any `console.log` that may receive `api_key` or ciphertext.
  `loadCredential()` returns the plaintext with a short scope; don't pass the whole object on.
- `last4` is the only identifier shown in the UI; never expose `api_key_iv`, `api_key_tag` or
  `api_key_encrypted` through the API.

## Emergency: revoking a client's own key
If a client reports that their own key leaked (not the master key):
- `DELETE /api/v1/ai/credentials/:id`, or set `is_active=false` in the database.
- The client creates a new credential with a new key as usual.
- The agent version that uses the deleted credential stops running (FK ON DELETE RESTRICT keeps it
  consistent; the DELETE endpoint refuses if the version is published).
