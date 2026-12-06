# PostgreSQL

Relational database for cluster workloads.

## Overview

[PostgreSQL](https://www.postgresql.org/) database deployed via Bitnami Helm chart, providing persistent storage for applications.

## Repository Structure

```
postgres-k8s/
├── application.yaml  # ArgoCD Application manifest
├── resources/        # Additional resources
└── values.yaml       # Helm values
```

## Configuration

- Helm chart: bitnami/postgresql v15.5.31
- Single primary, no read replica (`readReplicas.replicaCount: 0`)
- Persistent storage enabled
- Automated backups (if configured)

## App databases

`primary.initdb.scripts` in values.yaml only run on an empty data directory, so they never
run again on this instance. New app roles/databases are created by hand with `psql`
(see e.g. `apps/paperless/README.md`). Declarative roles/databases come with the move to
CloudNativePG during the cluster migration (TODO.md).

| Database | Role | Created by |
|---|---|---|
| `homeassistant_db` | `homeassistant` | initdb script in values.yaml |
| `paperless` | `paperless` | manual psql (apps/paperless/README.md) |

## Links

- Namespace: `postgres`
