#!/usr/bin/env bash
# nexatect-keep.sh : makes ONE backup bundle of everything nexatect still has on this server (server 2), for its revival on server 1.
# His word (27 Dec 2026 03:41 PKT): "Is liye kuch bhi hamesha ke liye delete nahi hoga ... BILKUL SAHI HAI YEH BACKUP BANAO SERVER 1 PE RAHY GA".
# NOTHING is deleted, moved or restarted. The only write is the new bundle in /root/nexatect-keep (folder 0700, file 0600) with its
# SHA-256 AND SHA-512 beside it. The paths come from his read-only look (nexatect-look.sh, 27 Dec 03:41):
#   the opendkim key folder of nexatect.com, Caddy's nexatect ACME account folder(s) and any nexatect certificate folder,
#   the postfix recipient_access file, the opendkim tables and the current Caddyfile (as text).
# The copy to server 1 is NOT done here: it goes over his own server 1 / server 2 tunnel only after a read-only look on server 1.
set -uo pipefail
OUT=/root/nexatect-keep; STAMP="$(date +%Y%m%d-%H%M%S)"; B="$OUT/nexatect-server2-$STAMP.tar.gz"
umask 077
L="$(mktemp)"; trap 'rm -f "$L"' EXIT
add() { [ -e "$1" ] && printf '%s\n' "$1" >> "$L"; }
add /etc/opendkim/keys/nexatect.com
for base in /var/lib/caddy/.local/share/caddy /root/.local/share/caddy; do
  [ -d "$base" ] || continue
  find "$base/acme" -maxdepth 4 -type d -iname '*nexatect*' 2>/dev/null >> "$L"
  find "$base/certificates" -maxdepth 2 -type d -iname '*nexatect*' 2>/dev/null >> "$L"
done
add /etc/postfix/recipient_access
for f in /etc/opendkim/KeyTable /etc/opendkim/SigningTable /etc/opendkim/TrustedHosts /etc/opendkim.conf; do add "$f"; done
add /etc/caddy/Caddyfile
sort -u "$L" -o "$L"
echo "== files and folders in the bundle"; sed 's/^/   /' "$L"
[ -s "$L" ] || { echo "FAIL: nothing found to keep, nothing written"; exit 1; }
mkdir -p "$OUT"; chmod 700 "$OUT"
tar -czf "$B" --files-from="$L" 2>/dev/null || { echo "FAIL: the bundle could not be made"; rm -f "$B"; exit 1; }
chmod 600 "$B"
tar -tzf "$B" >/dev/null 2>&1 || { echo "FAIL: the bundle does not read back"; exit 1; }
( cd "$OUT" && sha256sum "$(basename "$B")" > "$(basename "$B").sha256" && sha512sum "$(basename "$B")" > "$(basename "$B").sha512" )
chmod 600 "$B".sha256 "$B".sha512
echo "== bundle"
echo "   $B ($(stat -c %s "$B") bytes, $(tar -tzf "$B" | wc -l) entries)"
echo "   SHA-256 $(cut -c1-16 "$B.sha256")..."
echo "   SHA-512 $(cut -c1-16 "$B.sha512")..."
echo "PROOF nexatect keep: one bundle with both hashes; nothing on the server was deleted, moved or restarted."
