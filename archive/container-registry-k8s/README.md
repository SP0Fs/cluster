# Container Registry

Private Docker registry for the SP0Fs Kubernetes cluster.

## Overview

Self-hosted [Docker Registry](https://docs.docker.com/registry/) for storing container images internally.

## Repository Structure

```
container-registry-k8s/
├── application.yaml  # ArgoCD Application manifest
├── resources/        # Additional resources
└── values.yaml       # Helm values
```

## Usage

Push images:
```bash
docker push registry.spof.local/image:tag
```

Pull images:
```bash
docker pull registry.spof.local/image:tag
```

## Links

- Registry: https://registry.spof.local

## Archived (2026-12-03)

Never deployed: the chart repository `https://helm.docker-registry.io` no longer exists (and chart
version 2.10.2 isn't in the successor repo `https://twuni.github.io/docker-registry.helm` either),
so the `registry` namespace stayed empty. No workload used a private registry.
To revive it, start from the twuni chart (3.x) and a Traefik Ingress.
