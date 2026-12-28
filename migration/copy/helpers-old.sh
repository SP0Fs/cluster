#!/usr/bin/env bash
# Helper pods on the OLD cluster: mount the volumes of the stopped apps READ-ONLY under /v/<pvc>.
set -euo pipefail
pod() { ns=$1; shift; m=""; v=""; i=0
  for c in "$@"; do i=$((i+1)); m+="{\"name\":\"v$i\",\"mountPath\":\"/v/$c\",\"readOnly\":true},"; v+="{\"name\":\"v$i\",\"persistentVolumeClaim\":{\"claimName\":\"$c\",\"readOnly\":true}},"; done
  cat <<J
{"apiVersion":"v1","kind":"Pod","metadata":{"name":"migration-copy","namespace":"$ns","labels":{"app":"migration-copy"}},"spec":{"automountServiceAccountToken":false,"terminationGracePeriodSeconds":5,"nodeSelector":{"kubernetes.io/hostname":"hp-elitedesk"},"containers":[{"name":"c","image":"docker.io/library/debian:stable-slim","command":["sleep","infinity"],"resources":{"requests":{"cpu":"10m","memory":"16Mi"}},"volumeMounts":[${m%,}]}],"volumes":[${v%,}]}}
J
}
{ pod homeassistant ha-pvc esphome-nfs; pod matter matter-data matter-updates; pod openthread openthread-data; pod zigbee2mqtt zigbee2mqtt-data
  pod mosquitto mosquitto; pod paperless paperless-data paperless-nfs; pod sparky-fitness sparkyfitness-data
} | kubectl --context default apply -f -
