#!/usr/bin/env bash
# bak-move-progress.sh  (AWAM row 11 phase P8 AW-BILL step 8c) READ ONLY.
# Shows how far bak-move-box.sh APPLY=1 has come while it runs (its own window shows nothing until the end because of | tail).
# Changes nothing, touches no file, prints no key.
set -u
WORK=/var/lib/anexomail-bak-move
echo "== is the move still running"
# the move runs as bash /dev/fd/63 (process substitution), so it is found by its scp copy to the box
if pgrep -f 'scp -q -P 23' >/dev/null 2>&1; then echo "   YES, a copy to the Storage Box is running now (do not press Ctrl+C)"; else echo "   no copy running this second"; fi
L=$(ls -t "$WORK"/moved-*.tsv 2>/dev/null | head -1)
[ -n "$L" ] && echo "   moved list last written $(( ( $(date +%s) - $(stat -c %Y "$L") ) )) seconds ago"
if [ -n "$L" ]; then
  N=$(wc -l < "$L" 2>/dev/null || echo 0)
  B=$(awk -F'\t' '{s+=$2} END{printf "%.1f", s/1048576}' "$L" 2>/dev/null)
  echo "== moved so far in this run: $N files, $B MB (list $L)"
  echo "   last file: $(tail -1 "$L" 2>/dev/null | cut -f1)"
else
  echo "== no moved list yet"
fi
T=$( { wc -l < "$WORK/plan.tsv"; } 2>/dev/null || echo 0)
echo "== planned in this run: $T files"
echo "== disk now"; df -h / | tail -1
echo "DONE (read only, nothing changed)"
