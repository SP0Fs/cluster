# OpenThread Border Router

OpenThread Border Router for Matter / Thread support.

## Overview

[OpenThread Border Router](https://openthread.io/guides/border-router) bridges
a Thread mesh network to an IPv6 network (Ethernet / Wi-Fi). With the OTBR pod
running on the cluster, Home Assistant's Matter integration can commission
Matter-over-Thread devices and Home Assistant can act as the Thread
credentials authority.

## Hardware

- **Radio:** SMLIGHT SLZB-07Mg24 (VID/PID `10c4:ea60`) flashed with OpenThread
  RCP firmware. Appears at `/dev/ttyUSB1` on `fujitsu-esprimo`.
- **Infra interface:** `eth0` on `fujitsu-esprimo` (the node's LAN NIC).

The ZBDongle-P at `/dev/ttyUSB0` continues to serve Zigbee2MQTT. The two
dongles share the same VID/PID (CP210x USB-UART bridge) and are
distinguished by **device serial** (`ATTRS{serial}`) in the Akri udev rule.

## Configuration

- Host network + NET_ADMIN capability (no privileged mode).
- Thread dataset persisted on the `openthread-data` PVC (Longhorn).
- Akri `akri-openthread-usb` resource bound to the SLZB-07 dongle (capacity 1).

## Links

- Web UI: https://otbr.leibold.tech (mTLS)
- REST API (HA Matter integration target): http://fujitsu-esprimo:8081
- Border Agent mDNS: `_meshcop._udp` on the LAN (port 19791)
- Namespace: `openthread`

## Host prerequisites

IP forwarding, router advertisements and the firewall are configured in
`nixos-config` (`server/smart-home`).

Persistent Thread state lives on the `openthread-data` PVC (Longhorn), so no host directory is needed.

## Research

See `docs/research/otbr-k8s-deployment.md` for the full design investigation.
