#!/usr/bin/env bash
# files.sh <ns> <src pod|deploy/x> <container> <src dir> <pvc> <dst subdir|.> [tar exclude]
# Reads from the OLD cluster (default), writes to the volume on the NEW one (fujitsu).
set -uo pipefail
ns=$1 src=$2 c=$3 sd=$4 pvc=$5 sub=$6 ex=${7:-}
o="kubectl --context default -n $ns"; n="kubectl --context fujitsu -n $ns"; d=/v/$pvc/$sub; l="$pvc/$sub"
x=""; p=""; [ -n "$ex" ] && { x="--exclude=./$ex"; p="! -path './$ex/*' ! -path './$ex'"; }
for try in 1 2 3; do
  # WIPE=1 empties the target volume on the NEW cluster first (test data only); retries always do.
  if [ "${WIPE:-0}" = 1 ] || [ $try -gt 1 ]; then $n exec migration-copy -- sh -c "[ ! -d $d ] || find $d -mindepth 1 -maxdepth 1 ! -name lost+found -exec rm -rf {} +" </dev/null; fi
  $n exec migration-copy -- sh -c "mkdir -p $d && [ -z \"\$(ls -A $d | grep -vxE 'lost.found')\" ]" </dev/null || { echo "SKIP $l: target not empty"; exit 1; }
  $o exec $src -c $c -- sh -c "tar cf - $x -C $sd . 2>/dev/null | gzip -1" </dev/null 2>/dev/null | $n exec -i migration-copy -- sh -c "gzip -dc | tar xpf - --numeric-owner -C $d" 2>/dev/null; e=${PIPESTATUS[*]}
  [ "$e" = "0 0" ] && break; echo "$l: try $try failed (exit $e)"
done
sums="find . -type f $p ! -path './lost+found/*' -exec sha256sum {} + | sed 's/  /|/' | sort -t'|' -k2"
a=$($o exec $src -c $c -- sh -c "cd $sd && $sums" </dev/null 2>/dev/null); b=$($n exec migration-copy -- sh -c "cd $d && $sums" </dev/null)
df=$(diff <(echo "$a") <(echo "$b") | grep '^[<>]' | cut -d'|' -f2 | sort -u)
echo "$l: exit=$e files old=$(echo -n "$a" | grep -c .) new=$(echo -n "$b" | grep -c .) differing=$(echo -n "$df" | grep -c .) $(echo "$df" | head -6 | xargs)"
