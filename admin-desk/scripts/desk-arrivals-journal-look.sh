#!/usr/bin/env bash
# ANEXOMAIL RESOLUTION HUB: READ-ONLY look at the server journal around the 2 refused arrival lines (ids 430 and 431, key founder-bridge-1, 8 Dec 2026 13:40:24 and 13:40:43 UTC = 18:40 PKT).
# His 9 Dec 2026 17:08 word: find out WHICH PROGRAM sent them (the lines carry no address). Changes NOTHING: only journalctl, systemctl list-*, ps. Prints only lines that mention the bridge, never a key, nonce or signature.
set +e
FROM="${FROM:-2026-12-08 13:38:00}"; TO="${TO:-2026-12-08 13:43:00}"
echo "== 1. units whose name holds bridge, founder or desk (name | active state)"
systemctl list-units --all --no-legend --plain 2>/dev/null | awk '{print $1" | "$3}' | grep -i "bridge\|founder\|desk" | head -30
echo "== 2. timers that exist (next | unit): a timer that fires at 13:40 UTC every day would explain a regular sender"
systemctl list-timers --all --no-legend --plain 2>/dev/null | awk '{print $1" "$2" "$3" | "$(NF-1)}' | head -30
echo "== 3. journal lines in the window ($FROM to $TO UTC) that mention the bridge (time | unit | line, 200 characters)"
journalctl --utc --since "$FROM" --until "$TO" --no-pager -o short-iso 2>/dev/null | grep -i "bridge\|glance\|founder-bridge" | cut -c1-260 | head -60
echo "== 4. which units wrote ANY line in the window (unit | lines): the sender must be one of the busy ones"
journalctl --utc --since "$FROM" --until "$TO" --no-pager -o json --output-fields=_SYSTEMD_UNIT 2>/dev/null | grep -o '"_SYSTEMD_UNIT":"[^"]*"' | sort | uniq -c | sort -rn | head -25
echo "== 5. the founder side and the Hub side: is the bridge reader running now (process | start)"
ps -eo lstart,cmd 2>/dev/null | grep -i "bridge\|anexomail-founder\|anexomail-desk" | grep -v grep | cut -c1-200 | head -10
echo "DONE: read only, nothing was changed"
