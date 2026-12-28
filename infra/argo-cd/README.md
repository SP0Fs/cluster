# Argo CD

Argo CD manages itself: `applications/infra/argo-cd.yaml` (chart version) and this
folder (values, AppProject). Upgrade by changing `targetRevision` in git; don't run
`helm upgrade` by hand.

UI: https://argocd.leibold.tech (client certificate), or without Traefik:
`kubectl -n argo-cd port-forward svc/argocd-server 8080:80`

## Bootstrap an empty cluster

The network (Cilium) comes from `nixos-config` first.

```sh
helm repo add argo https://argoproj.github.io/argo-helm
helm -n argo-cd upgrade --install argocd argo/argo-cd \
  --version 10.2.2 --create-namespace -f infra/argo-cd/values.yaml
kubectl apply -f infra/argo-cd/resources/project.yaml
# Restore the sealed-secrets private keys into namespace sealed-secrets here.
kubectl apply -f applications/root-application.yaml
```
