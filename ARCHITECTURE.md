# Architecture

## Nodes

k3s with embedded etcd on NixOS. The three etcd members keep a quorum when one of
them fails.

| Node | Hardware | Role | Runs |
|---|---|---|---|
| `fujitsu-esprimo` (192.168.178.98) | i3-3220, 8 GB | control plane, etcd | apps; both USB radios (Zigbee, Thread) |
| `hp` (192.168.178.99) | i5-4570S, 12 GB | control plane, etcd | apps |
| `rpi3b-marc` (192.168.178.37) | Raspberry Pi 3B+, 1 GB | etcd only | third vote, see [pi/](pi/README.md) |

All three carry `topology.kubernetes.io/zone=marc`. `c-nuc7` in the other network
(zone `chris`) is a [cluster of its own](nuc/README.md) for now
and joins later; its services are prepared and start with it.

Home Assistant, OpenThread and Matter are pinned to `fujitsu-esprimo`: the last two
need the Thread radio there. They don't move when that node fails.

## Network

```
Internet -> router :80/:443 -> Traefik (NodePort 30080/30443) -> Service -> Pod
LAN      -> MetalLB IP -----------------------------------------> Service -> Pod
```

| Part | Purpose |
|---|---|
| Cilium | Pod network, WireGuard between the nodes; Hubble shows the traffic |
| Traefik | HTTPS for `*.leibold.tech`; most hosts ask for a client certificate (mTLS) |
| cert-manager | Certificates over ACME HTTP-01 |
| MetalLB | Fixed LAN addresses, see below |

| Address | Service |
|---|---|
| 192.168.178.128 | Pi-hole (DNS, web UI) |
| 192.168.178.130 | Home Assistant |
| 192.168.178.131 | mongo-express |
| 192.168.179.8 | Pi-hole of the other network, prepared for c-nuc7 |

| Host | App | Client certificate |
|---|---|---|
| home.leibold.tech | Home Assistant | yes |
| esp.leibold.tech | ESPHome | yes |
| z2m.leibold.tech | Zigbee2MQTT | yes |
| otbr.leibold.tech | OpenThread Border Router | yes |
| paperless.leibold.tech | Paperless | yes |
| pihole.leibold.tech | Pi-hole | yes |
| spotify.leibold.tech | Your Spotify | yes |
| argocd.leibold.tech | Argo CD | yes |
| hubble.leibold.tech | Hubble UI | yes |
| sealed-secrets.leibold.tech | Sealed Secrets UI | yes |
| sparky.leibold.tech | SparkyFitness | no, the app can't present one |

## Storage

Longhorn keeps two copies of each volume, one on `fujitsu-esprimo` and one on `hp`.

| Class | Used for |
|---|---|
| `longhorn-marc` (default) | Everything that stays in this network |
| `longhorn` | Paperless and SparkyFitness files: not tied to a zone |
| `longhorn-chris` | Prepared for c-nuc7 in the other network |

Two copies protect against a broken disk, not against deleted data. There are no
automatic backups yet (see [TODO](TODO.md)).

## Smart home

```
Zigbee device -> Zigbee2MQTT -> Mosquitto -> Home Assistant
Thread device -> OpenThread Border Router -> Matter Server -> Home Assistant
```

Akri finds the USB radios and hands each one to its pod.

## Secrets

Only SealedSecrets are in git; the controller in the cluster decrypts them. Its
private keys are not in git: without a copy of them the secrets can't be restored.
