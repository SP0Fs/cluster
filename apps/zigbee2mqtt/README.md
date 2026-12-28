# Zigbee2MQTT

Zigbee bridge for smart home devices.

## Overview

[Zigbee2MQTT](https://www.zigbee2mqtt.io/) bridges Zigbee devices to MQTT, enabling control of many smart home devices without vendor lock-in.

## Configuration

- MQTT integration with mosquitto
- USB Zigbee adapter passthrough
- Availability tracking: mains devices offline after 10 min, battery devices (TRVs) after 25 h; HA alerts on offline TRVs

## Links

- UI: https://z2m.leibold.tech (mTLS)
- Namespace: `zigbee2mqtt`
