# Akri

Finds the two USB radios and offers each one to the scheduler as a resource, so a pod
gets exactly the stick it asks for.

| Resource | Stick | Used by |
|---|---|---|
| `akri.sh/akri-zigbee-usb` | ZBDongle-P | Zigbee2MQTT |
| `akri.sh/akri-openthread-usb` | SMLIGHT SLZB-07Mg24 | OpenThread Border Router |

Both sticks share a USB id and are told apart by serial number
(`resources/*-usb.yaml`). The CRDs in `resources/crds/` are managed here, not by the chart.
