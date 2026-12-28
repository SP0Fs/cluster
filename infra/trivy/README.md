# Trivy Operator

Continuous security scanning of the cluster, plus a web dashboard to browse the results.

## Overview

| Component | Chart | Values |
|---|---|---|
| [Trivy Operator](https://aquasecurity.github.io/trivy-operator/) | `aquasecurity/trivy-operator` | `values-operator.yaml` |
| [trivy-operator-dashboard](https://github.com/raoulx24/trivy-operator-dashboard) | `oci://ghcr.io/raoulx24/charts/trivy-operator-dashboard` | `values-dashboard.yaml` |

ArgoCD Application: `applications/infra/trivy.yaml`, namespace `trivy-system`.

The operator scans every workload's images and stores the results as CRDs:
- `VulnerabilityReport`: CVEs per container image
- `ConfigAuditReport`: Kubernetes misconfigurations (privileged, no limits, ...)
- `ExposedSecretReport`: secrets baked into images
- `RbacAssessmentReport`, `ClusterComplianceReport` (CIS, NSA), `InfraAssessmentReport`, `SbomReport`

Scan jobs use the built-in Trivy server (`trivy-server` StatefulSet), which holds the
CVE database once. Each job doesn't download it again. Reports are rescanned every 24h
(`scannerReportTTL`). The limit is one scan job at a time; two can overlap briefly.

## Dashboard

No Ingress on purpose: the CVE inventory stays inside the cluster.

```sh
kubectl -n trivy-system port-forward svc/trivy-operator-dashboard 8900:8900
# → http://localhost:8900
```

## Quick checks without the dashboard

```sh
kubectl get vulnerabilityreports -A -o wide        # CRITICAL/HIGH/... counts per image
kubectl get configauditreports -A -o wide
kubectl get exposedsecretreports -A -o wide
kubectl get clustercompliancereports               # CIS / NSA summary
```

## Metrics

The operator exposes Prometheus metrics (`trivy-operator` Service, port 80, `/metrics`).
There's no Prometheus yet. Once there is, enable `serviceMonitor.enabled` and import a
Grafana dashboard (e.g. grafana.com 16337).
