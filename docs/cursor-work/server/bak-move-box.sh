#!/usr/bin/env bash
# bak-move-box.sh  (20 Dec 2026, AWAM row 11 phase P8 AW-BILL step 8c; his 06:28 word: "STORAGE BOX MAIN LE JAO LEKIN YEH SERVER SE DIRECTLY CONNECTED HO")
# Frees disk space by MOVING (never deleting for ever) the OLDER program install copies (*.bak*) of FIVE Anexomail folders to his own Hetzner Storage Box,
# directly from this server over SSH port 23 with the server's own witness-b key and the box host key already pinned by the witness installer.
# DEFAULT = DRY RUN: it only prints the list (what moves, what stays). It moves only with APPLY=1.
# SCOPE (nothing else is ever looked at): only files whose name contains .bak, only directly inside (maxdepth 1):
#   /opt/anexomail-founder  /opt/anexomail-desk  /opt/anexomail-controlplane  /opt/anexomail-customer-relay  /opt/anexomail-rust/target/release
# NEVER touched (his standing rule, rec824 + rec827): the server 1 / server 2 tunnels, anything under /etc or /root, his backups (/root/anexomail-backups),
# any src folder, anexvox or any other project of his. This script reads two files it does not change: the witness key and the pinned box host key.
# KEEP: the newest 2 copies of every name stay on the server. A local copy is removed ONLY after the box holds the same bytes (SHA-256 checked on the box).
# Every moved file is written to a list (local and on the box) with its size and SHA-256, so any file can be brought back with one scp line.
# rec840 (his paste: client_loop: send disconnect: Connection reset; his word: CODES AUDIT KERO LOOPHOLE MILE AUTO FIX KERO):
#   APPLY=1 now runs DETACHED from the SSH window (setsid nohup, its own copy of this script from origin/main, log file), so a dropped
#   SSH connection can no longer stop it half way; a lock lets only one move run at a time; every moved line is written to the list
#   BEFORE the local copy is removed, and the list is copied to the box every 25 files and at the end, so no moved file is ever
#   without its record. bak-move-verify.sh (read only) proves each listed file is on the box with the same SHA-256.
set -u
FOLDERS=(/opt/anexomail-founder /opt/anexomail-desk /opt/anexomail-controlplane /opt/anexomail-customer-relay /opt/anexomail-rust/target/release)
KEEP="${KEEP:-2}"; APPLY="${APPLY:-0}"
ENVF=/etc/anexomail/org-witness-b.env
KEY=/etc/anexomail/org-witness-b.key
KNOWN=/var/lib/anexomail-org-witness-b/known_hosts
WORK=/var/lib/anexomail-bak-move
BOXUSER=$(grep -E '^ORG_WITNESS_MIRROR=' "$ENVF" 2>/dev/null | head -1 | sed -E 's/^ORG_WITNESS_MIRROR=([^@]+)@.*/\1/')
BOXHOST=$(grep -E '^ORG_WITNESS_HOST=' "$ENVF" 2>/dev/null | head -1 | cut -d= -f2)
BOXUSER="${BOXUSER:-u659696}"; BOXHOST="${BOXHOST:-u659696.your-storagebox.de}"
printf '%s' "$BOXUSER" | grep -Eq '^u[0-9]+(-sub[0-9]+)?$' || { echo "FAIL: box user looks wrong"; exit 2; }
printf '%s' "$BOXHOST" | grep -Eq '^[a-z0-9-]+\.your-storagebox\.de$' || { echo "FAIL: box host is not a Hetzner Storage Box"; exit 2; }
NODE=$(hostname -s 2>/dev/null | tr -cd 'a-zA-Z0-9-'); NODE="${NODE:-server}"
REMOTE_ROOT="anexomail-bak-move/$NODE"
mkdir -p "$WORK" 2>/dev/null; chmod 700 "$WORK" 2>/dev/null
# DETACH (rec840): the moving part must survive a dropped SSH window. The script is fetched again from origin/main into $WORK
# and started with setsid nohup; this window only prints where to watch. DETACHED=1 marks the copy that does the work.
if [ "$APPLY" = 1 ] && [ "${DETACHED:-0}" != 1 ]; then
  if git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/bak-move-box.sh > "$WORK/run.sh" 2>/dev/null && [ -s "$WORK/run.sh" ]; then
    chmod 700 "$WORK/run.sh"; LOGF="$WORK/move-$(date -u +%Y%m%dT%H%M%SZ).log"
    APPLY=1 DETACHED=1 KEEP="$KEEP" setsid nohup bash "$WORK/run.sh" > "$LOGF" 2>&1 < /dev/null &
    echo "== the move now runs on its own (it keeps running even if this SSH window closes)"
    echo "   log: $LOGF"
    echo "   watch it any time with the read-only progress line; check the box with the read-only verify line."
    exit 0
  fi
  echo "   NOTE: could not fetch a detached copy; running in this window (keep it open)"
fi
trap '' HUP
exec 9>"$WORK/move.lock"
if ! flock -n 9; then echo "FAIL: another move is already running (lock $WORK/move.lock). Nothing changed."; exit 4; fi
SSHO=(-p 23 -i "$KEY" -o BatchMode=yes -o IdentitiesOnly=yes -o ConnectTimeout=20 -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$KNOWN" -o GlobalKnownHostsFile=/dev/null -o ControlMaster=auto -o ControlPath="$WORK/cm-%r@%h" -o ControlPersist=120)
box(){ ssh -n "${SSHO[@]}" "$BOXUSER@$BOXHOST" "$@"; }   # -n: ssh never reads the loop list from stdin (rec830 fix: the first run moved only 1 file)
mb(){ awk -v b="$1" 'BEGIN{printf "%.1f", b/1048576}'; }

echo "== mode: $([ "$APPLY" = 1 ] && echo 'APPLY (moves files)' || echo 'DRY RUN (only the list, nothing changes)')"
echo "== disk now"; df -h / | tail -1
echo "== 1/4 the direct link to the Storage Box ($BOXUSER@$BOXHOST, port 23)"
[ -r "$KEY" ] || { echo "FAIL: the server key $KEY is not there (witness b was not set up). Nothing changed."; exit 3; }
[ -s "$KNOWN" ] || { echo "FAIL: the box host key is not pinned ($KNOWN). Nothing changed."; exit 3; }
if box ls >/dev/null 2>&1; then echo "   OK: this server is directly connected to the box (key login works, host key pinned)"
else echo "FAIL: the key login to the box does not work. Nothing changed."; exit 3; fi
box df -h 2>/dev/null | tail -1 | sed 's/^/   box space: /'
PROBE=$(box ls org-witness-b 2>/dev/null | head -1)
if [ -n "$PROBE" ] && box sha256sum "org-witness-b/$PROBE" 2>/dev/null | grep -Eq '^[0-9a-f]{64}'; then echo "   OK: the box can check SHA-256 itself"
else echo "   NOTE: the box SHA-256 check could not be proven now; in APPLY a file is removed only if the box answers the same SHA-256, otherwise it stays"; fi

echo "== 2/4 the list (newest $KEEP of every name stay)"
LIST="$WORK/plan.tsv"; : > "$LIST"
TOT_MOVE=0; TOT_KEEP=0; N_MOVE=0; N_KEEP=0
for D in "${FOLDERS[@]}"; do
  [ -d "$D" ] || { echo "   (not here) $D"; continue; }
  case "$D" in */src|*/src/*|/etc*|/root*) continue;; esac
  # name group = the file name up to its first ".bak"; newest first by change time
  find "$D" -maxdepth 1 -xdev -type f -name '*.bak*' -printf '%T@\t%s\t%p\n' 2>/dev/null \
  | awk -F'\t' -v keep="$KEEP" '{ n=$3; sub(/.*\//,"",n); g=n; sub(/\.bak.*/,"",g); print g "\t" $0 }' \
  | sort -t$'\t' -k1,1 -k2,2gr \
  | awk -F'\t' -v keep="$KEEP" '{ c[$1]++; print (c[$1]<=keep ? "KEEP" : "MOVE") "\t" $3 "\t" $4 }' > "$WORK/part.tsv"
  m=$(awk -F'\t' '$1=="MOVE"{n++; s+=$2} END{printf "%d %d", n, s}' "$WORK/part.tsv"); k=$(awk -F'\t' '$1=="KEEP"{n++; s+=$2} END{printf "%d %d", n, s}' "$WORK/part.tsv")
  set -- $m; mn=$1; ms=$2; set -- $k; kn=$1; ks=$2
  printf '   %-40s move %5d files %9s MB | keep %4d files %8s MB\n' "$D" "$mn" "$(mb "$ms")" "$kn" "$(mb "$ks")"
  awk -F'\t' '$1=="MOVE"{print $2 "\t" $3}' "$WORK/part.tsv" >> "$LIST"
  TOT_MOVE=$((TOT_MOVE+ms)); TOT_KEEP=$((TOT_KEEP+ks)); N_MOVE=$((N_MOVE+mn)); N_KEEP=$((N_KEEP+kn))
done
rm -f "$WORK/part.tsv"
echo "   TOTAL: move $N_MOVE files $(mb $TOT_MOVE) MB to the box; keep $N_KEEP files $(mb $TOT_KEEP) MB on the server"
if [ "$APPLY" != 1 ]; then
  echo "DONE (dry run, nothing changed). To move them: the same line with APPLY=1 in front of bash."
  exit 0
fi

echo "== 3/4 moving (copy, SHA-256 on the box, then remove the local copy)"
MOVED="$WORK/moved-$(date -u +%Y%m%dT%H%M%SZ).tsv"; : > "$MOVED"
push_list(){ scp -q -P 23 -i "$KEY" -o BatchMode=yes -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$KNOWN" -o GlobalKnownHostsFile=/dev/null -o ControlPath="$WORK/cm-%r@%h" "$MOVED" "$BOXUSER@$BOXHOST:$REMOTE_ROOT/${MOVED##*/}" < /dev/null 2>/dev/null; }
trap 'push_list' EXIT
ok=0; bad=0; freed=0
while IFS=$'\t' read -r SIZE P <&3; do
  [ -f "$P" ] || continue
  case "$P" in */src/*|/etc/*|/root/*) continue;; esac
  R="$REMOTE_ROOT$P"; RD="${R%/*}"
  L=$(sha256sum "$P" 2>/dev/null | cut -d' ' -f1)
  [ -n "$L" ] || { bad=$((bad+1)); echo "   SKIP (cannot read): $P"; continue; }
  box mkdir -p "$RD" >/dev/null 2>&1
  if ! scp -q -P 23 -i "$KEY" -o BatchMode=yes -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$KNOWN" -o GlobalKnownHostsFile=/dev/null -o ControlPath="$WORK/cm-%r@%h" "$P" "$BOXUSER@$BOXHOST:$R" 2>/dev/null; then
    bad=$((bad+1)); echo "   KEPT (copy failed): $P"; continue; fi
  B=$(box sha256sum "$R" 2>/dev/null | cut -d' ' -f1)
  if [ "$B" = "$L" ]; then
    # record FIRST (rec840), then remove: a stop between the two leaves a listed file that is still also on the server, never an unlisted one
    printf '%s\t%s\t%s\t%s\n' "$P" "$SIZE" "$L" "$R" >> "$MOVED" && sync -f "$MOVED" 2>/dev/null
    if rm -f -- "$P"; then ok=$((ok+1)); freed=$((freed+SIZE)); [ $((ok % 25)) -eq 0 ] && push_list
    else echo "   NOTE (listed, local copy could not be removed, it stays too): $P"; fi
  else bad=$((bad+1)); echo "   KEPT (SHA-256 on the box did not match): $P"; fi
done 3< "$LIST"
push_list \
  && echo "   the list of moved files is also on the box: $REMOTE_ROOT/${MOVED##*/}"
echo "   moved $ok files ($(mb $freed) MB freed); kept on the server because of a problem: $bad"
echo "   list on this server: $MOVED  (bring one back: scp -P 23 -i $KEY $BOXUSER@$BOXHOST:<box path> <server path>)"
echo "== 4/4 disk after"; df -h / | tail -1
ssh "${SSHO[@]}" -O exit "$BOXUSER@$BOXHOST" >/dev/null 2>&1
echo "NEXT: the polar-restart line, so the payment journal can write again."
echo "DONE"
