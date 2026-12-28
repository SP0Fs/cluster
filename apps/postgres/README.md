# PostgreSQL

Relational database for cluster workloads.

## Overview

[PostgreSQL](https://www.postgresql.org/) database deployed via Bitnami Helm chart, providing persistent storage for applications.

## Configuration

- Helm chart: bitnami/postgresql v15.5.31
- Single primary, no read replica (`readReplicas.replicaCount: 0`)
- Volume on Longhorn (`longhorn-marc`); no automatic backups yet

## App databases

`primary.initdb.scripts` in values.yaml only run on an empty data directory, so they never
run again on this instance. New app roles/databases are created by hand with `psql`
(see e.g. `apps/paperless/README.md`). Declarative roles/databases come with the move to
CloudNativePG (TODO.md).

| Database | Role | Created by |
|---|---|---|
| `homeassistant_db` | `homeassistant` | initdb script in values.yaml |
| `paperless` | `paperless` | manual psql (apps/paperless/README.md) |

## Links

- Namespace: `postgres`
