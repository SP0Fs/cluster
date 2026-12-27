#!/usr/bin/env bash
# Helper pods on the NEW cluster: mount the app volumes under /v/<pvc>, do nothing else.
set -euo pipefail
PG=docker.io/bitnamilegacy/postgresql@sha256:75c5d322fd11bb10a0e4ddebf4ab312aa9ec2bbcf2b64986f7d87127483e2b14
pod() { ns=$1; img=$2; shift 2
  m=""; v=""; i=0
  for c in "$@"; do i=$((i+1)); m+="{\"name\":\"v$i\",\"mountPath\":\"/v/$c\"},"; v+="{\"name\":\"v$i\",\"persistentVolumeClaim\":{\"claimName\":\"$c\"}},"; done
  cat <<J
{"apiVersion":"v1","kind":"Pod","metadata":{"name":"migration-copy","namespace":"$ns","labels":{"app":"migration-copy"}},"spec":{"automountServiceAccountToken":false,"terminationGracePeriodSeconds":5,"nodeSelector":{"topology.kubernetes.io/zone":"marc"},"containers":[{"name":"c","image":"$img","command":["sleep","infinity"],"securityContext":{"runAsUser":0,"runAsGroup":0},"resources":{"requests":{"cpu":"10m","memory":"16Mi"}},"volumeMounts":[${m%,}]}],"volumes":[${v%,}]}}
J
}
DEB=docker.io/library/debian:stable-slim
{ pod homeassistant $DEB ha-pvc esphome-config; pod matter $DEB matter-data matter-updates; pod openthread $DEB openthread-data
  pod zigbee2mqtt $DEB zigbee2mqtt-data; pod mosquitto $DEB mosquitto; pod paperless $DEB paperless-data paperless-files; pod pihole $DEB pihole-marc
  pod sparky-fitness postgres:18.3-alpine sparkyfitness-data sparkyfitness-db; pod mongodb mongo:6 mongodb-data; pod postgres $PG data-postgres-postgresql-primary-0
} | kubectl --context fujitsu apply -f -
