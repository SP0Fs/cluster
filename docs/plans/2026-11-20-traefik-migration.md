# Migrate from ingress-nginx to Traefik

**Why:** the community `kubernetes/ingress-nginx` controller was retired (no releases or
security fixes after March 2026). It is the only internet-facing component and enforces
mTLS for most apps. We run chart 4.12.1, which is older than the final release.

**Target:** Traefik v3 (chart `traefik/traefik` 42.4.1), plain `networking.k8s.io/v1`
Ingresses with `ingressClassName: traefik`, plus a few shared Traefik CRDs in the
`traefik` namespace. Gateway API can follow later on the same controller.

## Design: Traefik in front, nginx behind it during the migration

```
router :80/:443 ──► Traefik NodePort 30080/30443
                      ├─ host already migrated  → Traefik terminates TLS (+ mTLS) → app
                      └─ host not migrated yet  → SNI passthrough / HTTP catch-all → ingress-nginx (unchanged)
```

- Traefik runs next to nginx on new NodePorts, so nothing changes until the router is switched.
- `infra/traefik/resources/nginx-fallback.yaml` passes every not-yet-migrated host
  through to nginx, which still terminates TLS and checks the client certificate as today.
- Migrating an app = one commit: change its Ingress and remove its host from the passthrough list.
  No downtime, and rollback means reverting that commit.
- Rolling back the whole thing means pointing the router back at nginx's NodePorts (32366/30197).

Shared building blocks (namespace `traefik`):

| Resource | Replaces | Reference from an Ingress |
|---|---|---|
| `TLSOption mtls` + `SealedSecret spof-ca` (CA cert only) | `auth-tls-verify-client`, `auth-tls-secret`, `auth-tls-verify-depth` | `traefik.ingress.kubernetes.io/router.tls.options: traefik_mtls@kubernetescrd` |
| `Middleware web-defaults` (chain: `redirect-https` + `security-headers`: HSTS, nosniff, referrer policy, X-Frame-Options SAMEORIGIN) | nginx's default ssl-redirect | `traefik.ingress.kubernetes.io/router.middlewares: traefik_web-defaults@kubernetescrd` |
| `TLSOption default` (TLS ≥ 1.2, `sniStrict`) | nginx's TLS defaults | applies automatically to TLS routers without `router.tls.options` |

## Phases

### Phase 1: deploy Traefik (nothing changes for users)
Files: `applications/infra/traefik.yaml`, `infra/traefik/`.

Checks after the ArgoCD sync:
```sh
kubectl -n traefik get pods -o wide            # 2 pods, one on each ingress=true node
kubectl get ingressclass                       # nginx + traefik, neither the default
# Passthrough to nginx works through Traefik (client cert still needed):
curl -sv --resolve home.leibold.tech:30443:192.168.178.99 https://home.leibold.tech:30443/ \
  --cert client.crt --key client.key -o /dev/null
curl -sv --resolve home.leibold.tech:30080:192.168.178.99 http://home.leibold.tech:30080/ -o /dev/null  # 308 → https
```

### Phase 2: switch the front door (user, on the router)
1. Change port forwarding on the router: 80 → `<node>:30080`, 443 → `<node>:30443`.
2. **In the same step**, switch cert-manager's HTTP-01 solver to Traefik (done 2026-12-06)
   (`infra/cert-manager/resources/issuer.yaml`, both issuers):
   ```yaml
   http01:
     ingress:
       ingressClassName: traefik   # was: class: nginx
   ```
   Why: once a host is on Traefik, its HTTP router redirects `/.well-known/acme-challenge/*`
   to HTTPS, so an nginx-class solver can't answer for it anymore. Traefik-class solver
   Ingresses have a longer rule, so they win over the app routers for every host.
   They are served on :80 before the catch-all to nginx.
3. Check that all sites still work. Optionally force a renewal on one cert
   (`cmctl renew -n zigbee2mqtt z2m-certs`) to prove ACME works.

### Phase 3: migrate one app per commit
Suggested order, lowest risk first:
1. `beszel` (Helm values, no mTLS: checks basic routing and cert reuse)
2. `esphome`, `zigbee2mqtt`, `openthread`, `pihole` (plain mTLS)
3. `sealed-secrets-web` (Helm values + mTLS)
4. `sparky-fitness` (timeouts / body size)
5. `your-spotify` (path rewrite)
6. `homeassistant` (long-lived websockets; Ingress change only, the HA pod is not restarted)
7. `argocd` (HTTPS backend; do this last, it's how we fix things if something breaks)

(`matrix` was archived on 2026-12-03 and is no longer part of the migration.)

Per app:
- `ingressClassName: nginx` → `traefik` (Helm charts: `className` / `ingressClassName` value)
- drop every `nginx.ingress.kubernetes.io/*` annotation, then add as needed:

| nginx annotation | Traefik equivalent |
|---|---|
| `auth-tls-*` (verify-client, secret, depth) | `router.tls.options: traefik_mtls@kubernetescrd` |
| `auth-tls-error-page` | none: the handshake fails before HTTP, so no redirect is possible (the browser shows a TLS error) |
| `auth-tls-pass-certificate-to-upstream` | `PassTLSClientCert` middleware, only if an app actually reads the cert (none known) |
| `backend-protocol: HTTP` | default, drop it |
| `backend-protocol: HTTPS` (argocd) | Service annotation `traefik.ingress.kubernetes.io/service.serversscheme: https` + a `ServersTransport` with `insecureSkipVerify`, **or** `server.insecure: true` in argo-cd values (simpler) |
| `proxy-body-size` | none needed (Traefik doesn't limit body size by default) |
| `proxy-read-timeout` / `proxy-send-timeout` | none needed for responses (no default backend timeout); request reads limited by entrypoint `readTimeout: 600s` |
| `rewrite-target: /$2` + `use-regex` (your-spotify `/api`) | `stripPrefix` Middleware `/api` in the app namespace, path `/api` with `pathType: Prefix` |
| `force-ssl-redirect`, `ssl-passthrough` (argocd) | `web-defaults` middleware; passthrough was never active (it needs the controller flag `--enable-ssl-passthrough`) |

Ingress template:
```yaml
metadata:
  annotations:
    cert-manager.io/cluster-issuer: ca-issuer
    traefik.ingress.kubernetes.io/router.tls.options: traefik_mtls@kubernetescrd   # mTLS apps only
    traefik.ingress.kubernetes.io/router.middlewares: traefik_web-defaults@kubernetescrd
spec:
  ingressClassName: traefik
```
Then delete the host's `HostSNI` route from `infra/traefik/resources/nginx-fallback.yaml`
in the same commit. The existing `*-certs` TLS secrets are reused as they are.

Test: browser with client cert works; `curl` without a cert fails the handshake;
`curl http://…` → 308 to https.

### Phase 4: remove ingress-nginx
- Delete `applications/infra/ingress-nginx.yaml`, `infra/ingress-nginx/`,
  `infra/traefik/resources/nginx-fallback.yaml`.
- Optionally move Traefik to nginx's old NodePorts. The router already points at 30080/30443, so this isn't needed.
- The per-namespace `spof-cert` copies were only needed for nginx's `auth-tls-secret`. Delete them once nothing references them (they contain the CA **private key**, see below).
- Update README.md / ARCHITECTURE.md / DESIGN.md / CONTRIBUTING.md mentions of nginx.
  ARCHITECTURE.md also claims "Network Policies: default deny all", but no `NetworkPolicy`
  exists anywhere in the repo. Correct that section, or make it true (Phase 5).

### Phase 5: security hardening (after nginx is gone)
With Traefik as the only front door, harden it and the cluster behind it. In priority order:

#### 5.1 Network policies (highest value)
Today every pod can reach every other pod (Postgres, MongoDB, MQTT, HA, the k3s API from inside).
One compromised app is enough to reach all the others.
- One namespace per commit, like Phase 3: `default-deny` (ingress) + explicit allows.
- Typical allows: from the `traefik` namespace to the app port; app → its database; zigbee2mqtt / HA → mosquitto;
  DNS egress to kube-dns; and the Prometheus/monitoring scrape, if there is one.
- Start with ingress-only deny. Add egress deny later for the internet-facing apps (sparky-fitness, your-spotify).
- Watch out for host-network pods (HA, OTBR, Matter). NetworkPolicy doesn't apply to them, so check every
  consumer that talks to them before denying anything.
- k3s ships a NetworkPolicy controller (kube-router) by default. Verify it is not disabled (`--disable-network-policy`).

#### 5.2 CrowdSec in front of Traefik (attack stats + automatic IP bans)
Gives the statistics and blocking a honeypot would, but based on **real** traffic to our services, plus
the CrowdSec community blocklist. Components:
- CrowdSec Helm chart (`crowdsecurity/crowdsec`): agent DaemonSet parses the Traefik pod logs
  (collection `crowdsecurity/traefik`, plus `crowdsecurity/http-cve`, `crowdsecurity/base-http-scenarios`),
  and the LAPI stores decisions. Enrol in the free CrowdSec console for dashboards (attacks by type/country/IP).
- Bouncer: Traefik plugin `crowdsec-bouncer-traefik-plugin` as a Middleware in the `traefik` namespace,
  added to the `web-defaults` chain so every Ingress gets it. Bouncer key in a SealedSecret.
  Plugins are downloaded from plugins.traefik.io at startup. Either accept that outbound call or
  load the plugin locally (`experimental.localPlugins`). Pin the plugin version either way.

Prerequisites in `infra/traefik/values.yaml`:
- **Real client IPs.** With `externalTrafficPolicy: Cluster` (the NodePort default), traffic forwarded to the
  other node is SNATed, so CrowdSec would ban node IPs. Set `service.spec.externalTrafficPolicy: Local`.
  The router forwards to a single node, so that node must always run a Traefik pod (it does, one per
  `ingress=true` node). Check with the access log that the client IPs are public ones.
- **Access log.** Today only 4xx/5xx are logged. That is enough for most scenarios, but crawl/scan
  detection works better on all requests. Switch to `format: json` either way. Keep request headers dropped.
- Allowlist the LAN (`192.168.178.0/23`) and the cluster CIDRs in CrowdSec, so we can't ban ourselves.
- Limitation: requests without a client cert on mTLS hosts fail in the TLS handshake and never reach the
  access log or the bouncer. CrowdSec mainly protects the hosts without mTLS (beszel, sparky-fitness
  mobile API if it bypasses mTLS) and acts on IPs that were already banned elsewhere (community blocklist).
- Open question: which ports does the router forward besides 80/443 (SSH, the old Matrix federation port 8448, …)?
  Anything that bypasses Traefik isn't covered by CrowdSec.

#### 5.3 Dedicated mTLS CA
See "Known differences / follow-ups" below. Do it right after Phase 4, when the `spof-cert` copies go away.

#### 5.4 pi3 NFS backend (`ssd` StorageClass, 192.168.178.37)
Not Traefik-related, but part of the same hardening pass. The node runs an EOL OS (Raspberry Pi OS bullseye),
unattended-upgrades crashes on every run, and `/etc/exports` allows the whole LAN to mount `/ssd` as root
(`no_root_squash`). It holds the HA, Zigbee2MQTT, Matter, OTBR and Pi-hole data. Reflash (or move the
storage off pi3), restrict the exports to the cluster nodes, and add SSD backups. Planned for the cluster migration.

#### Decided against: honeypot
A honeypot container was considered for attack statistics and IP blacklisting, and rejected:
- The data would be internet background noise (Shodan/Censys/botnets), not attacks aimed at us.
- Scanner IPs rotate through large pools, so banning the IPs a honeypot saw does little. The CrowdSec
  community blocklist covers far more.
- A honeypot is attack surface by design, and it would run on the same nodes as HA and the NFS-backed data.
- mTLS already rejects most of what a honeypot would study, before HTTP.
If one is ever wanted for curiosity: separate device on an isolated VLAN, never in this cluster.

## Known differences / follow-ups
- **The mTLS CA is the k3s client CA** (`CN=k3s-client-ca@1734203794`), and its private key
  (`ca.key`) is copied into ~11 namespaces as `spof-cert`. Anyone who can read one of those
  secrets can sign a client cert that k3s accepts (e.g. `O=system:masters` → cluster-admin).
  Also, any k3s client cert (kubeconfigs) passes the web mTLS check. Recommended: a
  separate CA just for browser/device certs, issue new client certs, then put only its
  `ca.crt` into the `spof-ca` SealedSecret (`infra/traefik/resources/secret.yaml`).
- Client IP: for hosts still behind nginx, nginx now sees the Traefik pod as the client
  (same SNAT situation as before with NodePort). PROXY protocol could fix this, but it isn't worth it for the transition.
- Old `infra/ingress-nginx/podAntiAffinity` value was never applied (wrong key); both nginx
  pods run on hp-elitedesk. The Traefik values use `affinity`, so pods spread across both nodes.
