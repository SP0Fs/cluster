# Design Decisions

1. **Git is the source of truth.** Argo CD applies it and reverts manual changes.
2. **Small machines.** Prefer few, light components.
3. **This repository is public.** No plain secrets, ever.

| Topic | Choice | Why |
|---|---|---|
| Kubernetes | k3s on NixOS | One binary, runs on a Raspberry Pi; machines are reproducible from `nixos-config` |
| Control plane | Three etcd members | One machine may fail |
| GitOps | Argo CD, app of apps, manages itself | One place to see drift; upgrades are commits |
| Pod network | Cilium | Encryption between nodes, Hubble for debugging |
| Ingress | Traefik | The community ingress-nginx controller was retired; see [the migration](docs/plans/2026-11-20-traefik-migration.md) |
| Load balancer | MetalLB, L2 | Works with any switch |
| Storage | Longhorn | Volumes survive a node. NFS before it was a single point of failure and had broken file locks |
| Secrets | Sealed Secrets | No external service |
| Databases | PostgreSQL shared, MongoDB for Your Spotify, own Postgres for SparkyFitness | What the apps support |

## Rules for manifests

- **Memory requests on every container**, measured plus some headroom. Without one a
  pod can land on the Raspberry Pi, which has no room for it.
- **`strategy: Recreate`** for a Deployment with a `ReadWriteOnce` volume.
- **Pin a pod to a node only for a reason that is written next to it** (USB device,
  Thread network). Otherwise select the zone,
  and `kubernetes.io/arch: amd64` if the image has no arm64 version.
- **Block style YAML** (`requests:` / `memory: 32Mi`), not `{memory: 32Mi}`.
- **Comments explain why**, not what.
