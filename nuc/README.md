# c-nuc7: standalone cluster

c-nuc7 (192.168.179.5, zone `chris`) is its own single-node k3s cluster with
only MetalLB and the Pi-hole of that network (192.168.179.8). It is not managed
by Argo CD. Docker on the same host (Immich, Portainer, ...) is independent.

- `pihole.yaml`: address pool, Pi-hole and its Service. State: `/mnt/pihole`.
- `metallb-v0.16.1.yaml`: upstream `metallb-native.yaml`, unchanged. Kept as a
  file because this node has no DNS while its own Pi-hole is down.
- `nuc.sh prepare | switch | rollback`: turned the node from an agent of the
  old cluster into its own server. The old state stays in
  `/var/lib/rancher/k3s.old-agent` and `/var/lib/kubelet.old-agent`. The old
  control plane is gone, so `rollback` no longer works.

## Joining the main cluster

Planned. With the label `topology.kubernetes.io/zone=chris` the node gets its
services by itself: the Pi-hole (`apps/pihole/resources/daemonset-chris.yaml`), its
address 192.168.179.8 (MetalLB pool `chris-local`) and the StorageClass
`longhorn-chris`.

- **Stop the Pi-hole of the standalone cluster first**, both use the same address
  and the same directory.
- **Keep `/mnt/pihole`**, or copy it back before the node joins. Otherwise the
  Pi-hole starts with empty settings.

## Change something

`kubectl --context nuc apply -f nuc/pihole.yaml`.
