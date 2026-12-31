#!/usr/bin/env bash
# ANEXOMAIL ADMIN DESK audit-export installer (D5a-4 OUTSIDE COPY, 23 Nov 2026). Every lookup-audit checkpoint is signed with the Desk's own Ed25519 key and written as one file OUTSIDE the database:
# 1) a local folder (/var/lib/anexomail-desk-audit), 2) his Hetzner Storage Box, folder /mnt/anexomail-box/desk-audit (the sshfs mount he already has; NO new password, NO new key, nothing of the founder or awam folders is touched).
# A systemd timer runs the job every 10 minutes. Every run compares ALL older files with the database: a rewritten or missing checkpoint = ledger line + high alert + failed run (exit 3).
# Own unit anexomail-desk-audit + timer. It does NOT touch Caddy, ufw, the founder or awam services, or the attachment folder of the Storage Box. Rerun is safe (files are never overwritten).
set -u
ROOT=/opt/anexomail-desk; SVC=anexomail-desk; AU=anexomail-desk-audit; BOX=/mnt/anexomail-box; LOCAL=/var/lib/anexomail-desk-audit; LLOCAL=/var/lib/anexomail-desk-ledger
echo "== AUDIT 1/4 read-only facts (the Storage Box mount)"
if command -v findmnt >/dev/null 2>&1 && findmnt -n "$BOX" >/dev/null 2>&1; then echo "   Storage Box mount: $(findmnt -n -o SOURCE,FSTYPE "$BOX" | head -1)"; BOXOK=1
else echo "   Storage Box is NOT mounted at $BOX right now: the local signed copy still works, the box copy starts the moment the mount is back (the timer retries)"; BOXOK=0; fi
[ -x "$ROOT/anexomail-desk" ] || { echo "FAIL: $ROOT/anexomail-desk missing (run desk-install first)"; exit 2; }
timeout 5 "$ROOT/anexomail-desk" ledger-verify /nonexistent-folder >/dev/null 2>&1; [ $? = 3 ] || { echo "FAIL: this Desk binary has no ledger-export (run desk-install again)"; exit 2; }
timeout 5 "$ROOT/anexomail-desk" audit-verify /nonexistent-folder >/dev/null 2>&1; [ $? = 3 ] || { echo "FAIL: this Desk binary has no audit-export (run desk-install again)"; exit 2; }
# 9 Dec 2026 (his 00:39 order, AD75): the name history heads are signed by the same timer (Ed25519 AND ML-DSA-65); the binary must carry the signer
NLS="$(timeout 20 "$ROOT/anexomail-desk" name-log-selftest 2>&1 | tail -1)"; case "$NLS" in "NAME LOG SELFTEST OK"*) echo "   name-log signer in this binary: $NLS";; *) echo "FAIL: this Desk binary has no name-log signer (run desk-install again): $NLS"; exit 2;; esac
echo "== AUDIT 2/4 unit + timer (own unit, same signing key and database login as the Desk, nothing else)"
D=/etc/systemd/system/$AU.service.d; mkdir -p "$D"
for f in sign.conf db.conf pq.conf; do [ -f /etc/systemd/system/$SVC.service.d/$f ] && cp -f /etc/systemd/system/$SVC.service.d/$f "$D/$f"; done   # pq.conf (9 Dec 2026): the ML-DSA seed credential, so the name-log signer can sign with both algorithms
[ -f "$D/sign.conf" ] && [ -f "$D/db.conf" ] || { echo "FAIL: the Desk's sign.conf or db.conf drop-in is missing (run desk-install first)"; exit 2; }
cat >/etc/systemd/system/$AU.service <<U
[Unit]
Description=Anexomail Admin Desk: sign and copy the lookup-audit checkpoints outside the database
After=network-online.target anexomail-desk.service
[Service]
Type=oneshot
User=$SVC
StateDirectory=$AU anexomail-desk-ledger
ExecStart=$ROOT/anexomail-desk audit-export $LOCAL
# T4h (29 Nov 2026): the signed LEDGER checkpoint notes (C2SP signed-note), local folder first; the Storage Box folder is added below only when it is mounted (fail closed otherwise)
ExecStartPost=/bin/sh -c 'exec $ROOT/anexomail-desk ledger-export $LLOCAL'
ExecStartPost=+/bin/sh -c 'if timeout -k 5 20 mountpoint -q $BOX; then timeout -k 5 30 install -d -m 750 $BOX/desk-ledger && exec timeout -k 10 300 $ROOT/anexomail-desk ledger-export $LLOCAL $BOX/desk-ledger; else echo "LEDGER EXPORT: Storage Box not mounted, local notes only"; fi'
# the Storage Box copy runs with the mount's rights (the + prefix); skipped, with a clear line, when the box is not mounted
ExecStartPost=+/bin/sh -c 'if timeout -k 5 20 mountpoint -q $BOX; then timeout -k 5 30 install -d -m 750 $BOX/desk-audit && exec timeout -k 10 300 $ROOT/anexomail-desk audit-export $BOX/desk-audit; else echo "AUDIT EXPORT: Storage Box not mounted, local copy only"; fi'
# 9 Dec 2026 (AD75, LAST on purpose: a failure here must never skip the outside copies above): the hybrid signature of every name-log head and the receipt that checks it again; no post-quantum key = nothing is signed (exit 4), a rejected half = exit 3
ExecStartPost=/bin/sh -c 'exec $ROOT/anexomail-desk name-log-sign'
# 31 Dec 2026 (his 06:22 word): a run that hangs (a stuck Storage Box mount) is ended after 15 minutes; the timer tries again 10 minutes later
TimeoutStartSec=15min
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true
PrivateDevices=true
RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX
MemoryDenyWriteExecute=true
U
cat >/etc/systemd/system/$AU.timer <<U
[Unit]
Description=Anexomail Admin Desk: audit checkpoint copy every 10 minutes
[Timer]
OnBootSec=2min
OnUnitActiveSec=10min
Persistent=true
[Install]
WantedBy=timers.target
U
systemctl daemon-reload && systemctl enable --now $AU.timer >/dev/null 2>&1
echo "== AUDIT 3/4 first run now (waits at most 120 seconds; a longer run goes on by itself, the install never waits on it)"
# 31 Dec 2026 (his 06:22 word "MERI HAAN HAI IS KO ROOT SE FIX KERO"): "systemctl start" of a oneshot waited for the whole run, with no limit,
# so a hung Storage Box held the Hub install for six hours. Now the run starts in the background and the install waits at most 120 seconds.
systemctl start --no-block $AU.service; RC=0; W=0
while [ $W -lt 120 ]; do
  ST="$(systemctl show -p ActiveState --value $AU.service 2>/dev/null)"
  case "$ST" in activating|reloading) sleep 3; W=$((W+3));; *) break;; esac
done
ST="$(systemctl show -p ActiveState --value $AU.service 2>/dev/null)"; RES="$(systemctl show -p Result --value $AU.service 2>/dev/null)"
case "$ST" in
  activating|reloading) echo "   the first run is still working after 120 seconds (most likely the Storage Box is slow); it goes on by itself and ends within 15 minutes; the install goes on";;
  failed) RC=1;;
  *) [ "$RES" = success ] || RC=1;;
esac
journalctl -u $AU.service -n 6 --no-pager -o cat 2>/dev/null | sed 's/^/   /'
echo "== AUDIT 4/4 proof: the files are checked WITHOUT the database (signatures + chain)"
V1="$(timeout -k 5 120 "$ROOT/anexomail-desk" audit-verify "$LOCAL" 2>&1 | tail -1)"; echo "   local: $V1"
if [ "$BOXOK" = 1 ] && timeout -k 5 20 test -d "$BOX/desk-audit"; then V2="$(timeout -k 5 120 "$ROOT/anexomail-desk" audit-verify "$BOX/desk-audit" 2>&1 | tail -1)"; echo "   box:   ${V2:-the Storage Box did not answer in 120 seconds; the local copy is checked above}"; fi
case "$V1" in "AUDIT FILES OK"*|"AUDIT FILES: no checkpoint"*) [ $RC = 0 ] && echo "OK: audit copies are on (timer every 10 min). Check any time: $ROOT/anexomail-desk audit-verify $BOX/desk-audit" || { echo "FAIL: the first run failed (paste the lines above)"; exit 7; };; *) echo "FAIL: audit files do not verify (paste the lines above)"; exit 7;; esac
