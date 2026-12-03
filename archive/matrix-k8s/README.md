# Matrix

End-to-end encrypted messaging server.

## Overview

[Matrix](https://matrix.org/) is an open protocol for real-time communication with end-to-end encryption, bridging to other networks like IRC, Slack, and Discord.

## Repository Structure

```
matrix-k8s/
├── application.yaml  # ArgoCD Application manifest
└── resources/        # Kubernetes manifests
```

## Components

- Synapse (homeserver)
- Element (web client)

## Links

- Element: https://element.spof.local
- Namespace: `matrix`

## Archived (2026-12-03)

Synapse was no longer in use. The ArgoCD Application and manifests were moved here unchanged,
except `resources/secrets.yaml` (Synapse DB password and registration secret in plaintext),
which was dropped from the archive. It's still in git history, so treat those values as leaked.

Still in the cluster after archiving, unless removed by hand:
- `synapse` (and `mas`) database + `synapse` role in the shared Postgres (`apps/postgres`)
- the `postgres-synapse` SealedSecret and the `01-synapse.sh` initdb script in `apps/postgres/values.yaml`
