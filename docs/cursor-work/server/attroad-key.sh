#!/usr/bin/env bash
# attroad-key.sh — K11.1 ATT-40 (his 25 Dec 2026 06:08 word D3: "HAAN MERE COMPUTER WOHI JO HUB AUR FOUNDER KA HAI AWAM KO BHI YEHI MILE GA").
# The VAULT KEY wraps every file key of the sealed attachments (AES-256-GCM). If it is lost, every sealed file is lost, so:
#   1) this script makes the key ONCE on the server (never overwrites one that exists), root only, 0600;
#   2) it prints only the key ID (first 16 bytes of SHA-256 over "anexo-attach-vault-v1|" and the key, the same as attroad_core::vault_id), never the key;
#   3) HIS HANDS: he copies the key file to his own computer (the one that holds the Hub and founder keys) and to a USB, and checks the ID there;
#   4) only after that he gives his word, and the database door attach_seal_key_copy279 records it (dry run, reason, one E225 line);
#      the E279 switch CHECK refuses to turn the sealer on before that confirmation and before the reader census is 0 (ATT-30).
# Usage (one line on his server, read the output):
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/attroad-key.sh) id
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/attroad-key.sh) make
set -euo pipefail
KEY="${ATTACH_VAULT_KEY_FILE:-/etc/anexomail/attach-vault.key}"
mode="${1:-id}"

vault_id() {
  # the ID is computed from the raw 32 key bytes, exactly as the engine does; the key itself is never printed
  python3 -I - "$KEY" <<'PY'
import hashlib, sys
k = bytes.fromhex(open(sys.argv[1]).read().strip())
assert len(k) == 32, "the vault key must be 32 bytes (64 hex characters)"
print(hashlib.sha256(b"anexo-attach-vault-v1|" + k).hexdigest()[:32])
PY
}

case "$mode" in
  make)
    [ "$(id -u)" -eq 0 ] || { echo "FAIL: run as root"; exit 2; }
    if [ -s "$KEY" ]; then
      echo "the vault key already exists; it is NEVER replaced (a new key would make every sealed file unreadable)"
    else
      umask 077
      mkdir -p "$(dirname "$KEY")"
      head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' > "$KEY.tmp"
      chmod 600 "$KEY.tmp"; mv -n "$KEY.tmp" "$KEY"
      echo "the vault key was made once at $KEY (root only, 0600)"
    fi
    echo "vault key ID: $(vault_id)"
    echo "NEXT (Aap ke haath): yeh file Aap apne computer (Hub aur founder wali chabiyon wala) aur USB par copy karein, wahan ID milayein, phir Claude ko batayein."
    ;;
  id)
    [ -s "$KEY" ] || { echo "no vault key on this server yet: nothing is sealed (the E279 switch stays OFF)"; exit 0; }
    echo "vault key ID: $(vault_id)"
    ;;
  *)
    echo "usage: attroad-key.sh id | make"; exit 2 ;;
esac
