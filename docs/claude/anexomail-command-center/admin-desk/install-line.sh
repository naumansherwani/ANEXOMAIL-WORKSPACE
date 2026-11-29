#!/usr/bin/env bash
# Prints the ONE fixed install line (his 25 Nov 2026 04:53 order: copy, never retype). Usage: install-line.sh sql | web | done sql | done web
# ONE COMMAND PER REPLY (his 25 Nov 03:09 / 03:21, 29 Nov 19:08 in anger): printing a line writes state/INSTALL-PENDING.txt; the OTHER kind is refused until `done <kind>` is run after his paste.
HERE="$(dirname "$0")"; F="$HERE/INSTALL-LINES-FINAL.txt"; P="$HERE/state/INSTALL-PENDING.txt"; mkdir -p "$HERE/state"
pending() { [ -f "$P" ] && awk '{print $1}' "$P"; }
case "$1" in
  sql|web)
    cur="$(pending)"
    if [ -n "$cur" ] && [ "$cur" != "$1" ]; then echo "REFUSED: ONE COMMAND PER REPLY. The $cur line is still waiting for his paste. Give only the $cur line again, or run: install-line.sh done $cur (after his paste) and give $1 in the NEXT reply." >&2; exit 3; fi
    echo "$1 issued $(date -u +%Y-%m-%dT%H:%MZ) waiting for his paste" > "$P"
    if [ "$1" = sql ]; then sed -n 2p "$F"; else sed -n 4p "$F"; fi;;
  done) [ "$2" = sql ] || [ "$2" = web ] || { echo "usage: install-line.sh done sql|web"; exit 2; }; [ "$(pending)" = "$2" ] && rm -f "$P"; echo "done $2: nothing is pending now";;
  *) echo "usage: install-line.sh sql|web|done sql|done web"; exit 2;;
esac
