# cert-manager

Gets and renews the TLS certificates from Let's Encrypt (HTTP-01 through Traefik, so
port 80 has to be reachable from the internet).

- `ca-issuer`: production, used by every Ingress
- `ca-issuer-stg`: staging, for tests without the rate limits
