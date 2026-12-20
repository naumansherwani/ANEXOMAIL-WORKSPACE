#!/usr/bin/env bash
# READ ONLY. Why the Polar engine says wal_writable false and seal_keys null.
# Prints disk space, owners and rights of the engine folders, the user the engine runs as,
# and whether that user can write each folder. Changes nothing. Never prints a secret.
E=/opt/polar-rust-payment
echo "== disk"
df -h "$E" 2>&1 | tail -1
df -i "$E" 2>&1 | tail -1
echo "== engine runs as"
PID=$(pm2 pid polar-rust-payment 2>/dev/null | tail -1)
U=$(ps -o user= -p "$PID" 2>/dev/null | tr -d ' ')
echo "pid $PID user ${U:-unknown}"
echo "== owners (user:group rights path)"
for d in "$E" "$E/wal" "$E/wal/pending" "$E/wal/done" "$E/wal/dead" "$E/wal/rejects" "$E/wal/activated" "$E/wal/journal" "$E/keys"; do
  if [ -e "$d" ]; then stat -c '%U:%G %a %n' "$d"; else echo "missing $d"; fi
done
echo "== can the engine user write"
if [ -n "$U" ]; then
  for d in "$E/wal/pending" "$E/wal/journal" "$E/wal/activated" "$E"; do
    if [ -d "$d" ]; then
      if sudo -n -u "$U" test -w "$d" 2>/dev/null || runuser -u "$U" -- test -w "$d" 2>/dev/null; then echo "yes $d"; else echo "NO  $d"; fi
    fi
  done
fi
echo "== journal files"
ls -la "$E/wal/journal" 2>&1 | tail -6
echo "== engine log lines about writing (last 8)"
pm2 logs polar-rust-payment --nostream --lines 300 2>/dev/null | grep -iE 'WAL write failed|Permission denied|No space|journal|seal' | tail -8 | cut -c1-200
echo "DONE (read only, nothing changed)"
