# SP0Fs Cluster

Everything that runs on the SP0Fs home lab Kubernetes cluster. Argo CD keeps the
cluster in step with this repository.

```
applications/   One Argo CD Application per component; root-application.yaml finds them
apps/           Workloads (Home Assistant, Paperless, Pi-hole, ...)
infra/          What the workloads need (network, storage, certificates, ...)
nuc/            c-nuc7: a separate one-node cluster, not managed by Argo CD
pi/             rpi3b-marc, the small third node
docs/           Plans and research, a record of their time
archive/        Retired apps, not deployed
```

The machines themselves (NixOS, k3s, firewall, disks) are configured in the
`nixos-config` repository.

- [Architecture](ARCHITECTURE.md): nodes, network, storage
- [Design](DESIGN.md): why it is built this way
- [Contributing](CONTRIBUTING.md): add or change an app
- [Bootstrap an empty cluster](infra/argo-cd/README.md)
- [TODO](TODO.md)
