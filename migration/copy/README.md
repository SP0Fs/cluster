# Data copy old cluster -> new cluster

Reads from context `default`, writes to the Longhorn volumes in context `fujitsu`.
Trial copy on 2026-12-28: every file, row count and base backup matched.

1. `helpers.sh`: idle `migration-copy` pods on the new cluster that mount the volumes.
2. `files.sh`, `pg.sh shared|sparky`, `mongo.sh`: copy and verify. `WIPE=1` empties the
   target volume first (`files.sh`, `mongo.sh`); `pg.sh` refuses an existing target.
3. Remove the helper pods before the apps start.

Run them one at a time: in parallel they saturate a WLAN link and streams get cut off.
For the final copy the apps are stopped, so `files.sh` needs helper pods with the volumes
mounted read-only on the old cluster as well. Stop the databases only after their copy.
