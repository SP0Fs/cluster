#!/usr/bin/env bash
# Final copy: writers stopped, both sets of helper pods running. Pi-hole follows separately.
cd "$(dirname "$0")"; export WIPE=1; h=migration-copy
date
./files.sh zigbee2mqtt $h c /v/zigbee2mqtt-data zigbee2mqtt-data .
./files.sh openthread $h c /v/openthread-data openthread-data .
./files.sh mosquitto $h c /v/mosquitto mosquitto .
./files.sh homeassistant $h c /v/ha-pvc ha-pvc .
./files.sh homeassistant $h c /v/esphome-nfs esphome-config .
./files.sh matter $h c /v/matter-data matter-data . updates
./files.sh matter $h c /v/matter-updates matter-updates .
./files.sh paperless $h c /v/paperless-data paperless-data .
for s in media consume export; do ./files.sh paperless $h c /v/paperless-nfs/$s paperless-files $s; done
for s in uploads backup; do ./files.sh sparky-fitness $h c /v/sparkyfitness-data/$s sparkyfitness-data $s; done
./pg.sh sparky
./mongo.sh
./pg.sh shared
date; echo FINAL-DONE
