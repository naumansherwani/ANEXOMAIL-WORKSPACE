#!/usr/bin/env bash
# bak-move-verify.sh  (AWAM row 11 phase P8 AW-BILL step 8c, rec840) READ ONLY.
# His word after his SSH window dropped during bak-move-box.sh APPLY=1: "MAIN DATA LOST KER CHUKA HOON ... CODES AUDIT KERO".
# Proves, file by file, that every file the move removed from this server is on his Storage Box with the SAME SHA-256.
# For every line of every moved list (/var/lib/anexomail-bak-move/moved-*.tsv): asks the box for the SHA-256 of the box copy.
#   OK       = the box copy has the same bytes
#   ON BOTH  = the box answer differs or is missing, but the local copy is still on the server (nothing lost)
#   LOST     = neither a matching box copy nor the local copy (should be 0; any such line is printed by name)
# Changes nothing on the server or the box, deletes nothing, prints no key. Uses the same pinned key and host key as the move.
set -u
WORK=/var/lib/anexomail-bak-move
ENVF=/etc/anexomail/org-witness-b.env
KEY=/etc/anexomail/org-witness-b.key
KNOWN=/var/lib/anexomail-org-witness-b/known_hosts
BOXUSER=$(grep -E '^ORG_WITNESS_MIRROR=' "$ENVF" 2>/dev/null | head -1 | sed -E 's/^ORG_WITNESS_MIRROR=([^@]+)@.*/\1/')
BOXHOST=$(grep -E '^ORG_WITNESS_HOST=' "$ENVF" 2>/dev/null | head -1 | cut -d= -f2)
BOXUSER="${BOXUSER:-u659696}"; BOXHOST="${BOXHOST:-u659696.your-storagebox.de}"
printf '%s' "$BOXUSER" | grep -Eq '^u[0-9]+(-sub[0-9]+)?$' || { echo "FAIL: box user looks wrong"; exit 2; }
printf '%s' "$BOXHOST" | grep -Eq '^[a-z0-9-]+\.your-storagebox\.de$' || { echo "FAIL: box host is not a Hetzner Storage Box"; exit 2; }
SSHO=(-p 23 -i "$KEY" -o BatchMode=yes -o IdentitiesOnly=yes -o ConnectTimeout=20 -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$KNOWN" -o GlobalKnownHostsFile=/dev/null -o ControlMaster=auto -o ControlPath="$WORK/vf-%r@%h" -o ControlPersist=120)
box(){ ssh -n "${SSHO[@]}" "$BOXUSER@$BOXHOST" "$@"; }
echo "== is a move running now"
if pgrep -f 'anexomail-bak-move/run.sh' >/dev/null 2>&1 || pgrep -f 'scp -q -P 23' >/dev/null 2>&1; then echo "   YES (the numbers below may still grow)"; else echo "   no"; fi
box ls >/dev/null 2>&1 || { echo "FAIL: cannot reach the box with the pinned key; nothing checked"; exit 3; }
ok=0; both=0; lost=0; total=0; bytes=0
for L in "$WORK"/moved-*.tsv; do
  [ -s "$L" ] || continue
  n=0
  while IFS=$'\t' read -r P SIZE SUM R <&3; do
    [ -n "${R:-}" ] || continue
    total=$((total+1)); n=$((n+1))
    B=$(box sha256sum "$R" 2>/dev/null | cut -d' ' -f1)
    if [ "$B" = "$SUM" ]; then ok=$((ok+1)); bytes=$((bytes+SIZE))
    elif [ -f "$P" ]; then both=$((both+1)); echo "   ON BOTH (box copy not matching, local copy still here): $P"
    else lost=$((lost+1)); echo "   LOST: $P  (box path $R)"; fi
  done 3< "$L"
  echo "   list ${L##*/}: $n lines"
done
echo "== result: $total listed files; OK on the box $ok ($(awk -v b=$bytes 'BEGIN{printf "%.1f", b/1048576}') MB); on both $both; LOST $lost"
ssh "${SSHO[@]}" -O exit "$BOXUSER@$BOXHOST" >/dev/null 2>&1
if [ "$total" -gt 0 ] && [ "$lost" -eq 0 ]; then echo "VERDICT: nothing lost. Every removed file is on the Storage Box with the same SHA-256."
elif [ "$total" -eq 0 ]; then echo "VERDICT: no moved list found; nothing was removed by the move."
else echo "VERDICT: $lost file(s) need attention (named above)."; fi
echo "DONE (read only, nothing changed)"
