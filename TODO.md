# TODO

## High Priority

- [ ] Automatic backups (Longhorn volumes, Postgres, MongoDB) to a place outside the cluster
- [ ] Test disaster recovery (restore from Git and backups)
- [ ] Test the failure of one control plane node
- [ ] Move the shared Postgres from the Bitnami chart (bitnamilegacy images, no updates) to
  CloudNativePG: declarative roles (`spec.managed.roles`) and `Database` CRDs replace the
  manual psql steps for app databases (homeassistant, paperless). Migrate data via
  `pg_dumpall` or CNPG's `bootstrap.initdb.import`.
- [ ] Pin images that follow `latest`, `stable` or no tag (Home Assistant, Matter, OpenThread,
  ESPHome, SparkyFitness, Your Spotify, mongo-express)
- [ ] Update Mosquitto (1.6.12 is from 2020; the chart brings nothing newer)
- [ ] Give Your Spotify its own MongoDB user instead of the admin account

## Medium Priority

### Operations
- [ ] Set up monitoring stack (Prometheus + Grafana)
- [ ] Configure Loki for log aggregation
- [ ] Set up alerting with Alertmanager
- [ ] Document backup/restore procedures
- [ ] Liveness/readiness probes where they are missing (Home Assistant, Zigbee2MQTT, OpenThread,
  ESPHome, Pi-hole, SparkyFitness, Your Spotify, mongo-express)
- [ ] Akri images follow `latest` (`useLatestContainers`)

## Low Priority

- [ ] Set up Vault for additional secret management
- [ ] Add network policies to all namespaces
- [ ] Implement service mesh (Istio/Linkerd) for observability

## Ideas

- [ ] GitHub Actions runner for CI/CD
- [ ] Self-hosted runner for GitOps
- [ ] External DNS with cert-manager (DNS-01 challenge)
- [ ] Multiple replicas for critical services
- [ ] GPU support for ML workloads

---

*Last updated: 2026-12-28*
