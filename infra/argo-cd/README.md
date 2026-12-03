# Argo CD

Argo CD is **not** managed by Argo CD itself. It is a Helm release installed by hand:

| | |
|---|---|
| Release | `argocd` in namespace `argo-cd` |
| Chart | `argo/argo-cd` 10.2.2 (Argo CD v3.4.6), last upgraded 2026-08-12 |
| Values | `values.yaml` in this folder (identical to `helm -n argo-cd get values argocd` on 2026-12-03) |

## Upgrade

```sh
helm repo add argo https://argoproj.github.io/argo-helm && helm repo update
helm -n argo-cd diff upgrade argocd argo/argo-cd --version <chart> -f infra/argo-cd/values.yaml   # helm-diff plugin, optional
helm -n argo-cd upgrade argocd argo/argo-cd --version <chart> -f infra/argo-cd/values.yaml
```
Then update the chart version in the table above. Keep `values.yaml` in sync with what is deployed.

## History

`application.yaml` (removed 2026-12-03) described an older install, release `argo-cd`, chart 6.1.0
(Argo CD v2.10.1). It was not applied by anything. The remaining objects of that release
(`argo-cd-argocd-application-controller` StatefulSet, `argo-cd-argocd-redis` Deployment/Service)
are leftovers and can be deleted.
