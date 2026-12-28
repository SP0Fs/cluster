#!/usr/bin/env bash
# pg.sh shared|sparky: consistent live base backup, then checked against its own manifest.
set -uo pipefail
if [ $1 = shared ]; then ns=postgres; src=postgres-postgresql-primary-0; c=postgresql; t=/v/data-postgres-postgresql-primary-0/data; own=1001:1001
 cmd='PGPASSWORD="$POSTGRES_REPLICATION_PASSWORD" pg_basebackup -h 127.0.0.1 -U "$POSTGRES_REPLICATION_USER" -D - -Ft -X fetch -c fast | gzip -1'
else ns=sparky-fitness; src=sparkyfitness-db-0; c=postgres; t=/v/sparkyfitness-db/18/docker; own=70:70; cmd='pg_basebackup -U sparky -D - -Ft -X fetch -c fast | gzip -1'; fi
n="kubectl --context fujitsu -n $ns"
[ "${WIPE:-0}" = 1 ] && $n exec migration-copy -- sh -c "pgrep -x postgres && exit 1; rm -rf $t" </dev/null
$n exec migration-copy -- sh -c "[ ! -e $t ] && mkdir -p $t" </dev/null || { echo "SKIP $1: target exists"; exit 1; }
s=$SECONDS; kubectl --context default -n $ns exec $src -c $c -- sh -c "$cmd" </dev/null | $n exec -i migration-copy -- sh -c "gzip -dc | tar xpf - -C $t"; e=${PIPESTATUS[*]}
echo "$1: exit=$e $((SECONDS-s))s"
$n exec migration-copy -- sh -c "pg_verifybackup $t 2>&1 | tail -3; chown -R $own $(dirname $t); chown $own $t; chmod 700 $t; du -sh $t" </dev/null
# Bitnami only: without this marker the image reruns the initdb scripts on existing data and crashes.
if [ $1 = shared ]; then $n exec migration-copy -- sh -c "touch $(dirname $t)/.user_scripts_initialized; chown $own $(dirname $t)/.user_scripts_initialized" </dev/null; fi
