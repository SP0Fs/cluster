# Paperless-ngx

Document management with OCR: scans/PDFs in, searchable archive out.

- URL: https://paperless.leibold.tech (Traefik, mTLS: browser needs the client cert)
- Namespace: `paperless`
- Image: `ghcr.io/paperless-ngx/paperless-ngx` (no Tika/Gotenberg: PDFs and images only,
  no Office documents or .eml parsing)

## Components

| Resource | What |
|---|---|
| `deployment.yaml` | Paperless (web UI, Celery worker, consumer, scheduler in one container), pinned to hp-elitedesk |
| `redis.yaml` | Valkey broker for the task queue, no persistence; NetworkPolicy lets only Paperless in |
| `pvc.yaml` | `paperless-data` (hostPath `/mnt/paperless-data` on hp-elitedesk: index, classifier, logs) and `paperless-nfs` (static PV, pi3 `/ssd/paperless` over **NFSv4**: `media/`, `consume/`, `export/` subPaths; v3 locking is broken, see pvc.yaml) |
| `ingress.yaml` | Traefik, mTLS + `web-defaults` (http→https redirect, security headers) |
| `secrets.yaml` | SealedSecret `paperless`: `db-password`, `secret-key` |

## Database

Uses the shared Postgres (`postgres` namespace), database and role `paperless`, created once
by hand (the chart's initdb scripts don't run on an existing instance). The password is the
`db-password` from the `paperless` secret; run this once Argo CD has created that secret:

```bash
PW=$(kubectl -n paperless get secret paperless -o jsonpath='{.data.db-password}' | base64 -d)
kubectl -n postgres exec -i postgres-postgresql-primary-0 -- \
  bash -c 'PGPASSWORD="$POSTGRES_POSTGRES_PASSWORD" psql -U postgres -v ON_ERROR_STOP=1' <<SQL
CREATE ROLE paperless LOGIN PASSWORD '$PW';
CREATE DATABASE paperless OWNER paperless ENCODING 'UTF8' TEMPLATE template0;
REVOKE CONNECT, TEMPORARY ON DATABASE paperless FROM PUBLIC;
SQL
unset PW
```

(The password is hex, so it's safe inside the SQL quotes. To rotate:
`ALTER ROLE paperless PASSWORD '...'` with the new secret value.)

## Secrets

SealedSecret `paperless` (keys `db-password`, `secret-key`). Without kubeseal: create the plain
Secret locally, seal it in the web UI (https://sealed-secrets.leibold.tech), save the output as
`resources/secrets.yaml`, delete the plain file:

```bash
umask 077
kubectl -n paperless create secret generic paperless \
  --from-literal=db-password="$(openssl rand -hex 24)" \
  --from-literal=secret-key="$(openssl rand -base64 48 | tr -d '\n')" \
  --dry-run=client -o yaml > /tmp/paperless-secret.yaml
```

## First start

1. Argo CD creates the namespace and secret; Paperless restarts until the database exists.
2. Create the role/database (above). Paperless recovers on its next restart.
3. The first start runs all migrations (a few minutes, covered by the startup probe).
4. Open the URL: on first visit Paperless asks you to create the superuser.

## Adding documents

- Web UI upload / drag & drop, or a mobile app that supports client certificates (mTLS).
- Files dropped into the `consume/` subdirectory of the NFS volume are picked up
  (polling every 30 s, since inotify doesn't work on NFS).
- Mail: configure IMAP accounts in the UI (Mail), Paperless fetches them itself.

## Backup

The documents live in `media/` on NFS, the metadata in Postgres. For a portable,
self-contained backup: `kubectl -n paperless exec deploy/paperless -- document_exporter ../export`
(writes to the `export/` subPath).
