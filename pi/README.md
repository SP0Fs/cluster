# rpi3b-marc

Raspberry Pi 3B+ (909 MB RAM, SD card), 192.168.178.37. NixOS since 2026-12-28,
configured in the nixos-config repo (`hosts/server/rpi3b-marc`).

- Third etcd vote, so one of the three machines may fail.
- Small node: runs kubelet and Cilium, but no API server, controller manager or
  scheduler (they need more memory than the Pi has). Its role in
  `kubectl get nodes` is `etcd`.
- No taint. The kubelet reserves 450 Mi for k3s and the OS, which leaves about
  25 Mi of memory requests after Cilium and Akri. Pods that request more stay on the
  other nodes. **Pods without a memory request can still land here**, so set one.
- Longhorn and MetalLB run on amd64 nodes only (`infra/longhorn`,
  `infra/metallb`). Longhorn applies its selector to the CSI plugin and the
  engine image once all volumes have been detached at the same time.

## Update

Update all three machines together, k3s versions must match. The Pi can't build
its own system; see the nixos-config repo for the build host.

    nixos-rebuild switch --flake .#rpi3b-marc \
      --target-host cveit@192.168.178.37 --build-host cveit@192.168.178.99 --sudo

## Back to Debian

The old system is in `/old-root`, its boot files are in `debian/` on the FAT
partition of the SD card. Copying those back over the new ones starts the old
kernel, but `/old-root` has to be moved back to `/` as well.
