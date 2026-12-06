# TODO

## High Priority

- [ ] Verify all apps sync correctly in Argo CD
- [ ] Test disaster recovery (restore from Git)

### your-spotify

- [ ] Create sealed secret `your-spotify-secrets` in `your-spotify` namespace with:
  - `SPOTIFY_CLIENT_ID`
  - `SPOTIFY_CLIENT_SECRET`
  - `JWT_SECRET`
  (credentials must come from your Spotify developer app at https://developer.spotify.com)
- [ ] Fix image pull: `yooooomi/your_spotify_server` and `yooooomi/your_spotify_client` are on docker.io and subject to rate limiting. Consider mirroring to GHCR (the internal registry was archived on 2026-12-03).

## Cluster migration

- [ ] Move the shared Postgres from the Bitnami chart (bitnamilegacy images, no updates) to
  CloudNativePG: declarative roles (`spec.managed.roles`) and `Database` CRDs replace the
  manual psql steps for app databases (homeassistant, paperless). Migrate data via
  `pg_dumpall` or CNPG's `bootstrap.initdb.import`.
- [ ] NFS: the `ssd` provisioner mounts NFSv3, but file locking is broken (no `rpc.statd` on
  the nodes or on pi3: `[Errno 37] No locks available`). Paperless already uses a static
  NFSv4 PV. On the new storage, serve NFSv4 only (pi3 exports `/ssd` with `fsid=0`, so v4
  paths drop the `/ssd` prefix) and give the provisioner `mountOptions: [nfsvers=4]`.

## Medium Priority

### Operations
- [ ] Set up monitoring stack (Prometheus + Grafana)
- [ ] Configure Loki for log aggregation
- [ ] Set up alerting with Alertmanager
- [ ] Regular backup schedule for databases
- [ ] Document backup/restore procedures

## Low Priority

- [ ] Set up Vault for additional secret management
- [ ] Add network policies to all namespaces
- [ ] Implement service mesh (Istio/Linkerd) for observability
- [x] Set up continuous vulnerability scanning (Trivy Operator + dashboard, `infra/trivy/`)

## Ideas

- [ ] GitHub Actions runner for CI/CD
- [ ] Self-hosted runner for GitOps
- [ ] External DNS with cert-manager (DNS-01 challenge)
- [ ] Multiple replicas for critical services
- [ ] GPU support for ML workloads

## Deprecations

- [ ] Remove separate app repos after migration complete

---

*Last updated: 2026-12-06*
