# Pi-hole

Network-wide ad blocker and DNS sinkhole, one instance per network.

## How it works

- This cluster runs the Pi-hole of the marc network. The chris one runs on
  c-nuc7's own cluster (`nuc/`).
- The API server copies `topology.kubernetes.io/zone` from the node onto the pod
  (`PodTopologyLabelsAdmission`); the Service selects on it.
- The Service uses `externalTrafficPolicy: Local`: clients keep their source IP and
  the IP is announced from the node running the Pi-hole.
- State (`/etc/pihole`) is on the Longhorn volume `pihole-marc`.
- Each network has its own web password SealedSecret `<network>-pihole-webpassword`
  (key `WEBPASSWORD`). All of them are mounted as `/run/secrets/pihole/<network>`,
  and `WEBPASSWORD_FILE=pihole/$(ZONE)` picks the pod's own file. Without that
  file, Pi-hole keeps the password hash in its `pihole.toml`.
- Upstream DNS is cloudflared (DoH) as a sidecar on `127.0.0.1#5053`.
- `listeningMode=all`, so either instance can serve the other network as a
  backup DNS (e.g. 192.168.179.8 as secondary DNS for marc).

## Access

| Network | Service | DNS / Web UI | Ingress |
|---|---|---|---|
| marc | `marc-pihole` | 192.168.178.128 (`/admin`) | https://pihole.leibold.tech/admin (mTLS) |
| chris | on c-nuc7, see `nuc/` | 192.168.179.8 (`/admin`) | - |
