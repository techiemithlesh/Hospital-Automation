# Security Policy

## Supported versions

This project is distributed as a rolling release from the `main` branch. Security fixes are applied only to the latest version, so keep your installation up to date (`bash hostgator-setup-kit/update.sh` when self-hosted).

| Version | Supported |
| --- | --- |
| `main` (latest) | ✅ |
| Old snapshots | ❌ |

## Reporting a vulnerability

**Don't open a public issue for vulnerabilities.**

For a flaw in the original DeskcommCRM code, use [GitHub's private vulnerability report](https://github.com/melgarafael/DeskcommCRM/security/advisories/new). It reaches only the maintainers of the original project, and the history stays auditable.

What the original project says to expect:

- **Confirmation of receipt** within 7 days.
- **Assessment and reply** within 30 days, with a fix plan when confirmed.
- **Credit** in the published advisory, if you want it.

## Scope

Reports about these are especially useful:

- Data leaking between tenants (bypassing RLS or the `organization_id` filter)
- Bypassing authentication/RBAC (roles `viewer`/`agent`/`manager`/`admin`, super-admin)
- Exposure of personal data: contacts, conversations, WhatsApp media
- Injection through webhook payloads (WAHA, Nuvemshop) or the `/api/v1` API
- Leaked secrets (API keys, bearer tokens, session cookies)

Whoever hosts a self-hosted installation is responsible for it. Server configuration problems (firewall, VPS TLS and so on) are outside the project's scope, but improvements to the installation kit are welcome as a normal issue.
