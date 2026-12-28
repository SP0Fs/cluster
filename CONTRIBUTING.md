# Contributing

## Add an app

1. Put the manifests in `apps/<name>/resources/` (Helm: values in `apps/<name>/values.yaml`).
   Rules: [DESIGN.md](DESIGN.md#rules-for-manifests).
2. Create `applications/apps/<name>.yaml`. The root application picks up every file there:

   ```yaml
   apiVersion: argoproj.io/v1alpha1
   kind: Application
   metadata:
     name: <name>
     namespace: argo-cd
   spec:
     project: spof-cluster
     source:
       repoURL: "https://github.com/SP0Fs/cluster.git"
       targetRevision: main
       path: apps/<name>/resources
     destination:
       server: "https://kubernetes.default.svc"
       namespace: <name>
     syncPolicy:
       automated:
         prune: true
         selfHeal: true
       syncOptions:
         - CreateNamespace=true
   ```
3. Web access: copy an existing `ingress.yaml`, see [Traefik](infra/traefik/README.md).

## Secrets

**Never commit a plain Secret**, the repository is public. Seal it in the web UI
(https://sealed-secrets.leibold.tech) or with `kubeseal`, and commit the result.

## Change something

Commit, push, Argo CD syncs by itself. Changes made with `kubectl` are reverted.
To go back, revert the commit.

Removing an Application file does not delete its resources (no finalizer).
**Deleting an Application in the Argo CD UI does by default, including its volumes.**

Before pushing a change that restarts Mosquitto, Zigbee2MQTT, Matter, OpenThread or
Home Assistant: devices are briefly unavailable, and automations may react to that.

## Commit messages

[Conventional Commits](https://www.conventionalcommits.org/): `feat(paperless): ...`,
`fix(traefik): ...`, `docs: ...`, `chore: ...`
