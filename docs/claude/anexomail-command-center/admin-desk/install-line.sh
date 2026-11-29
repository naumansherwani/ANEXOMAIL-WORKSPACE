#!/usr/bin/env bash
# Prints the ONE fixed install line (his 25 Nov 2026 04:53 order: copy, never retype). Usage: install-line.sh sql | web | mail | done sql | done web
# ONE COMMAND PER REPLY (his 25 Nov 03:09 / 03:21, 29 Nov 19:08 in anger): printing a line writes state/INSTALL-PENDING.txt; the OTHER kind is refused until `done <kind>` is run after his paste.
HERE="$(dirname "$0")"; F="$HERE/INSTALL-LINES-FINAL.txt"; P="$HERE/state/INSTALL-PENDING.txt"; mkdir -p "$HERE/state"
pending() { [ -f "$P" ] && awk '{print $1}' "$P"; }
case "$1" in
  sql|web|mail)
    # his 30 Nov 2026 rule (AGENTS.md Rule 75): no pull line without a REAL wire test written in the newest contract
    CUR="$HERE/../../../tech-contracts/CURRENT.md"
    if [ -r "$CUR" ]; then B="$(awk 'NR==1{print;next} /^# TECH CONTRACT FOR PHASE/{exit} {print}' "$CUR")"
      if ! echo "$B" | grep -q '^WIRED TEST:' || echo "$B" | grep -q 'WIRED: NO'; then echo "REFUSED (Rule 75): the newest contract has no 'WIRED TEST: <command> = pass (<date>)' line, or says WIRED: NO. Wire it and run the real test first."; exit 3; fi
    fi
    cur="$(pending)"
    if [ -n "$cur" ] && [ "$cur" != "$1" ]; then echo "REFUSED: ONE COMMAND PER REPLY. The $cur line is still waiting for his paste. Give only the $cur line again, or run: install-line.sh done $cur (after his paste) and give $1 in the NEXT reply." >&2; exit 3; fi
    echo "$1 issued $(date -u +%Y-%m-%dT%H:%MZ) waiting for his paste" > "$P"
    if [ "$1" = sql ]; then sed -n 2p "$F"; elif [ "$1" = mail ]; then sed -n 6p "$F"; else sed -n 4p "$F"; fi;;
  all)
    # his 30 Nov 2026 01:17 rule (Rule 75b): ALL install lines of a tested phase in ONE reply, in order SQL, WEB, MAIL
    bash "$0" sql >/dev/null || exit $?
    echo "1 SQL:"; sed -n 2p "$F"; echo "2 WEB:"; sed -n 4p "$F"; echo "3 MAIL:"; sed -n 6p "$F"; echo "all issued $(date -u +%Y-%m-%dT%H:%MZ) waiting for his pastes" > "$P";;
  done) [ "$2" = sql ] || [ "$2" = web ] || [ "$2" = mail ] || [ "$2" = all ] || { echo "usage: install-line.sh done sql|web|mail"; exit 2; }; [ "$(pending)" = "$2" ] && rm -f "$P"; echo "done $2: nothing is pending now";;
  *) echo "usage: install-line.sh sql|web|mail|done sql|done web|done mail"; exit 2;;
esac
