#!/usr/bin/env bash
# Turns c-nuc7 from an agent of the old cluster into its own k3s server.
#
#   sudo bash nuc.sh prepare    download everything, nothing changes
#   sudo bash nuc.sh switch     the change itself (DNS is off for a few minutes)
#   sudo bash nuc.sh rollback   back to the old cluster (gone since 2026-12-28)
#
# Nothing is deleted: the old k3s state is moved to *.old-agent. /mnt and
# Docker are not touched.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
[ "$(id -u)" = 0 ] || { echo "Bitte mit sudo starten."; exit 1; }
[ "$(hostname)" = c-nuc7 ] || { echo "Das Skript ist nur für c-nuc7."; exit 1; }

DATA=/var/lib/rancher/k3s
KUBELET=/var/lib/kubelet
UNIT=/etc/systemd/system/k3s.service
IMAGES=/var/lib/k3s-standalone-images
VERSION='v1.36.3+k3s1'
APP_IMAGES=(
  docker.io/visibilityspots/cloudflared:v2026.1.2
  docker.io/pihole/pihole:2026.10.1
  quay.io/metallb/controller:v0.16.1
  quay.io/metallb/speaker:v0.16.1
)
say() { printf '\n== %s\n' "$*"; }

prepare() {
  k3s --version | grep -qF "$VERSION" || { echo "k3s ist nicht $VERSION"; exit 1; }
  mkdir -p "$IMAGES"
  local url="https://github.com/k3s-io/k3s/releases/download/${VERSION/+/%2B}"
  say "k3s-Images laden (260 MB)"
  curl -fsSL "$url/sha256sum-amd64.txt" -o "$IMAGES/SHA256"
  if ! (cd "$IMAGES" && grep 'images-amd64.tar.zst$' SHA256 | sha256sum -c --quiet 2>/dev/null); then
    curl -fL# "$url/k3s-airgap-images-amd64.tar.zst" -o "$IMAGES/k3s-airgap-images-amd64.tar.zst"
    (cd "$IMAGES" && grep 'images-amd64.tar.zst$' SHA256 | sha256sum -c --quiet)
  fi
  say "Pi-hole- und MetalLB-Images laden"
  for i in "${APP_IMAGES[@]}"; do k3s ctr images pull --platform linux/amd64 "$i" >/dev/null; echo "   $i"; done
  k3s ctr images export --platform linux/amd64 "$IMAGES/apps.tar" "${APP_IMAGES[@]}"
  touch "$IMAGES/ready"
  say "Vorbereitet. Bisher wurde nichts umgestellt."
}

switch() {
  [ -e "$IMAGES/ready" ] || { echo "Erst: sudo bash nuc.sh prepare"; exit 1; }
  [ ! -e "$DATA.old-agent" ] || { echo "$DATA.old-agent gibt es schon, wurde schon umgestellt?"; exit 1; }
  [ -s /mnt/pihole/pihole.toml ] || { echo "/mnt/pihole fehlt"; exit 1; }

  say "Alten Worker stoppen"
  systemctl disable --now k3s-agent
  /usr/local/bin/k3s-killall.sh >/dev/null 2>&1 || true
  if grep -qE " ($DATA|$KUBELET)" /proc/mounts; then
    echo "Es sind noch Volumes eingehängt, Abbruch:"; grep -E " ($DATA|$KUBELET)" /proc/mounts
    systemctl enable --now k3s-agent; exit 1
  fi
  mv "$DATA" "$DATA.old-agent"
  [ ! -d "$KUBELET" ] || mv "$KUBELET" "$KUBELET.old-agent"
  [ -d /mnt/pihole.before-switch ] || cp -a /mnt/pihole /mnt/pihole.before-switch

  say "Neuen Master starten"
  mkdir -p "$DATA/agent/images"
  cp "$IMAGES"/k3s-airgap-images-amd64.tar.zst "$IMAGES"/apps.tar "$DATA/agent/images/"
  if ufw status | grep -q "^Status: active"; then
    ufw allow from 10.42.0.0/16 comment 'k3s pods' >/dev/null
    ufw allow from 10.43.0.0/16 comment 'k3s services' >/dev/null
    ufw route allow from 10.42.0.0/16 comment 'k3s pods' >/dev/null
    ufw route allow to 10.42.0.0/16 comment 'k3s pods' >/dev/null
    for n in 192.168.178.0/24 192.168.179.0/24; do
      ufw allow from "$n" to any port 6443 proto tcp comment 'k3s api' >/dev/null
    done
  fi
  cat > "$UNIT" <<UNITEOF
[Unit]
Description=k3s server (standalone cluster)
After=network-online.target
Wants=network-online.target

[Service]
Type=notify
KillMode=process
Delegate=yes
LimitNOFILE=1048576
LimitNPROC=infinity
LimitCORE=infinity
TasksMax=infinity
TimeoutStartSec=0
Restart=always
RestartSec=5s
ExecStartPre=-/sbin/modprobe br_netfilter
ExecStartPre=-/sbin/modprobe overlay
ExecStart=/usr/local/bin/k3s server --prefer-bundled-bin --disable=traefik,servicelb,metrics-server,local-storage --tls-san=192.168.179.4 --tls-san=192.168.179.5 --node-label=topology.kubernetes.io/zone=chris

[Install]
WantedBy=multi-user.target
UNITEOF
  systemctl daemon-reload
  systemctl enable --now k3s
  for _ in $(seq 60); do k3s kubectl get node c-nuc7 >/dev/null 2>&1 && break; sleep 2; done
  k3s kubectl wait --for=condition=Ready node/c-nuc7 --timeout=180s

  say "MetalLB und Pi-hole einrichten"
  k3s kubectl apply -f metallb-v0.16.1.yaml >/dev/null
  k3s kubectl -n metallb-system rollout status deploy/controller --timeout=180s
  k3s kubectl -n metallb-system rollout status ds/speaker --timeout=180s
  # The webhook answers a moment after the controller is ready.
  for _ in $(seq 30); do k3s kubectl apply -f pihole.yaml >/dev/null 2>&1 && break; sleep 3; done
  k3s kubectl apply -f pihole.yaml
  k3s kubectl -n pihole rollout status deploy/pihole --timeout=180s

  install -o spof -g spof -m 600 /etc/rancher/k3s/k3s.yaml /home/spof/k3s-nuc.yaml
  k3s kubectl -n pihole get pods,svc
  say "Fertig. Pi-hole sollte wieder unter 192.168.179.8 antworten."
}

rollback() {
  [ -d "$DATA.old-agent" ] || { echo "Kein alter Stand vorhanden."; exit 1; }
  systemctl disable --now k3s 2>/dev/null || true
  /usr/local/bin/k3s-killall.sh >/dev/null 2>&1 || true
  if grep -qE " ($DATA|$KUBELET)" /proc/mounts; then
    echo "Es sind noch Volumes eingehängt, bitte neu versuchen."; exit 1
  fi
  local stamp; stamp=$(date +%s)
  rm -f "$UNIT"
  [ ! -d "$DATA" ] || mv "$DATA" "$DATA.standalone-$stamp"
  [ ! -d "$KUBELET" ] || mv "$KUBELET" "$KUBELET.standalone-$stamp"
  mv "$DATA.old-agent" "$DATA"
  [ ! -d "$KUBELET.old-agent" ] || mv "$KUBELET.old-agent" "$KUBELET"
  systemctl daemon-reload
  systemctl enable --now k3s-agent
  say "Der NUC ist wieder Worker im alten Cluster."
}

case "${1:-}" in
  prepare|switch|rollback) "$1" ;;
  *) sed -n '2,10p' "$0"; exit 1 ;;
esac
