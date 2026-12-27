#!/usr/bin/env bash
# Dump from the running MongoDB, restore through a temporary mongod on the new volume, compare counts.
set -uo pipefail
o="kubectl --context default -n mongodb exec deploy/mongodb --"; n="kubectl --context fujitsu -n mongodb exec"
cnt='db.getMongo().getDBNames().filter(d=>d!="local"&&d!="config").sort().forEach(d=>{const x=db.getSiblingDB(d);x.getCollectionNames().sort().forEach(c=>print(d+"."+c,x[c].countDocuments({}),x[c].getIndexes().length))})'
[ "${WIPE:-0}" = 1 ] && $n migration-copy -- sh -c 'pgrep -r R,S,D mongod && exit 1; find /v/mongodb-data -mindepth 1 -maxdepth 1 ! -name lost+found -exec rm -rf {} +' </dev/null
$n migration-copy -- sh -c '[ -z "$(ls -A /v/mongodb-data | grep -v lost.found)" ]' </dev/null || { echo "SKIP mongo: target not empty"; exit 1; }
$n migration-copy -- sh -c 'chown 999:999 /v/mongodb-data; setpriv --reuid=999 --regid=999 --clear-groups mongod --dbpath /v/mongodb-data --bind_ip 127.0.0.1 --wiredTigerCacheSizeGB 0.25 --fork --logpath /tmp/mongod.log | tail -1' </dev/null
$o sh -c 'exec mongodump --quiet -u "$MONGO_INITDB_ROOT_USERNAME" -p "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --gzip --archive' </dev/null | $n -i migration-copy -- mongorestore --gzip --archive --drop 2>&1 | tail -2; echo "exit=${PIPESTATUS[*]}"
a=$($o sh -c 'mongosh --quiet -u "$MONGO_INITDB_ROOT_USERNAME" -p "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --eval "$1"' _ "$cnt" </dev/null); b=$($n migration-copy -- mongosh --quiet --eval "$cnt" </dev/null)
echo "collections old=$(echo "$a" | wc -l) new=$(echo "$b" | wc -l)"; diff <(echo "$a") <(echo "$b") && echo "counts and indexes identical"
$n migration-copy -- sh -c 'mongod --dbpath /v/mongodb-data --shutdown | tail -1; ls -A /v/mongodb-data | wc -l' </dev/null
