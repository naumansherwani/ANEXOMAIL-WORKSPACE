#!/usr/bin/env bash
# ORG-S2 (11 Dec 2026): connect the Hetzner Storage Box as the second head witness (instance b). Run it ONCE on the server, as root:
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/org-witness-box.sh) 2>&1 | tail -25
# What it does: makes a NEW ssh key only for this job (no passphrase, only this server's witness user can read it), puts its PUBLIC half on the Storage Box with Hetzner's own install-ssh-key
# helper (the Storage Box password is asked by ssh at the prompt, typed by the owner, never stored and never printed), proves the key works, then writes /etc/anexomail/org-witness-b.env.
# It starts nothing: the WEB line (pull.sh) installs and starts witness b (the installer also pins the box host key and prints its fingerprints). Safe to run twice (nothing is made again).
# The box answers on SSH port 23 and runs no programs, so witness b itself runs on this server; the box only keeps a copy of its journal and last heads. Hetzner snapshots of the box (Console) are what a
# person with root on this server cannot reach: switch the automatic snapshots ON there.
set -u
ETC="${ORG_WITNESS_ETC:-/etc/anexomail}"; BOXUSER="${BOXUSER:-u659696}"; BOXHOST="${BOXHOST:-u659696.your-storagebox.de}"; PORT=23
KEY="$ETC/org-witness-b.key"; ENVF="$ETC/org-witness-b.env"; STATE="${ORG_WITNESS_VARLIB:-/var/lib}/anexomail-org-witness-b"
[ "$(id -u)" = 0 ] || [ -n "${ORG_WITNESS_ETC:-}" ] || { echo "FAIL: run as root"; exit 2; }
printf '%s' "$BOXUSER" | grep -Eq '^u[0-9]+(-sub[0-9]+)?$' || { echo "FAIL: BOXUSER must look like u659696"; exit 2; }
printf '%s' "$BOXHOST" | grep -Eq '^[a-z0-9-]+\.your-storagebox\.de$' || { echo "FAIL: BOXHOST must be a Hetzner Storage Box host (name.your-storagebox.de)"; exit 2; }
if [ -s "$ENVF" ] && [ "${RESET:-0}" != 1 ]; then echo "   already set up: $ENVF exists. Next: the WEB line (pull.sh) installs and starts witness b. (RESET=1 makes it again)"; exit 0; fi
mkdir -p "$ETC"
SSHBASE=(-p "$PORT" -o BatchMode=yes -o ConnectTimeout=15 -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$ETC/org-witness-b.known" -o IdentitiesOnly=yes)
echo "== 1/4 key"
if [ ! -s "$KEY" ]; then
  ssh-keygen -q -t ed25519 -N '' -C anexomail-org-witness-b -f "$KEY" >/dev/null 2>&1 || { echo "FAIL: ssh-keygen"; exit 3; }
  chmod 600 "$KEY"; echo "   new key made (only for this job): $(ssh-keygen -lf "$KEY.pub" | cut -d' ' -f1-2)"
else echo "   key already there: $(ssh-keygen -lf "$KEY.pub" | cut -d' ' -f1-2)"; fi
works(){ ssh "${SSHBASE[@]}" -i "$KEY" "$BOXUSER@$BOXHOST" ls >/dev/null 2>&1; }
echo "== 2/4 does the box already accept this key?"
if works; then echo "   yes, nothing to upload"; else
  echo "   no: uploading the PUBLIC half. Type the Storage Box password when ssh asks (it is not stored or shown)."
  echo "   (the box must have SSH support ON in the Hetzner Console; it can take a few minutes after switching it on)"
  cat "$KEY.pub" | ssh -p "$PORT" -o ConnectTimeout=15 -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$ETC/org-witness-b.known" -o PreferredAuthentications=password,keyboard-interactive -o PubkeyAuthentication=no "$BOXUSER@$BOXHOST" install-ssh-key >/dev/null 2>&1 \
    || { echo "FAIL: the upload did not work (wrong password, SSH support off, or the box is not reachable on port $PORT). Nothing was changed on the box."; exit 4; }
  echo "   uploaded"
fi
echo "== 3/4 proof"
works || { echo "FAIL: the key is on the box but the key login does not work yet (wait two minutes and run again)"; exit 5; }
echo "   key login to $BOXUSER@$BOXHOST works"
echo "== 4/4 settings"
umask 077
mkdir -p "$STATE" 2>/dev/null
cat > "$ENVF" <<ENV
# org witness, instance b (Hetzner Storage Box). Made by org-witness-box.sh; the program runs on this server, the box keeps a copy of its journal and last heads.
ORG_WITNESS_NAME=org-witness-b-$BOXUSER
ORG_WITNESS_KIND=storage_box
ORG_WITNESS_HOST=$BOXHOST
ORG_WITNESS_API=http://127.0.0.1:3200
ORG_WITNESS_STATE=$STATE
ORG_WITNESS_POLL_S=30
ORG_WITNESS_MIRROR=$BOXUSER@$BOXHOST:org-witness-b/
ORG_WITNESS_MIRROR_KEY=$KEY
ENV
chmod 600 "$ENVF"
echo "   written $ENVF"
echo "DONE: nothing is started yet. NEXT: the WEB line (pull.sh) installs and starts witness b and pins the box host key (compare the fingerprints it prints with the Hetzner Console)."
echo "ALSO: in the Hetzner Console switch the AUTOMATIC SNAPSHOTS of this Storage Box on: a snapshot keeps the old copy even if someone with root on this server overwrites the files."
exit 0
