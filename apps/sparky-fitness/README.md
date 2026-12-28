# SparkyFitness

Self-hosted nutrition / exercise / health tracker.

## Overview

[SparkyFitness](https://github.com/CodeWithCJ/SparkyFitness) — three components in namespace `sparky-fitness`:

| Component | Image | Port |
|---|---|---|
| `sparkyfitness-frontend` | `codewithcj/sparkyfitness` (nginx, proxies `/api`, `/uploads` to the server) | 80 |
| `sparkyfitness-server` | `codewithcj/sparkyfitness_server` (runs DB migrations on start) | 3010 |
| `sparkyfitness-db` | `postgres:18.3-alpine` (dedicated; the server creates its own `sparky_app` role) | 5432 |

Storage:
- `sparkyfitness-data` — Longhorn (`longhorn`), subPaths `uploads/`, `backup/`
- `sparkyfitness-db` — Longhorn (`longhorn-marc`)

Secrets: SealedSecret `sparkyfitness-secrets` (DB passwords, API encryption key, `BETTER_AUTH_SECRET`).
`BETTER_AUTH_SECRET` must never change — rotating it logs everyone out and locks out 2FA users.

## Access

No client certificate: the mobile app can't present one. Signup is disabled.

## Links

- UI: https://sparky.leibold.tech
- Namespace: `sparky-fitness`
