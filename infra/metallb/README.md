# MetalLB

Gives Services an address in the LAN (L2 mode).

| Pool | Range | Announced from |
|---|---|---|
| `marc-local` | 192.168.178.128-191 | nodes in the zone `marc` |
| `chris-local` | 192.168.179.8, 192.168.179.240-254 | nodes in the zone `chris` (c-nuc7, once it joins) |

Neither pool assigns addresses by itself. A Service names the pool and the address:

```yaml
metadata:
  annotations:
    metallb.io/address-pool: marc-local
    metallb.io/loadBalancerIPs: 192.168.178.131
```
