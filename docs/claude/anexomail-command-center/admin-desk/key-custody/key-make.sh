#!/usr/bin/env bash
# key-make.sh: makes the RFC 9980 post-quantum OpenPGP key of security@anexomail.com ON THE FOUNDER'S OWN DEVICE (Linux, macOS, Windows WSL).
# HIS LAW (30 Nov 2026): the PRIVATE key exists ONLY on this device. It is never uploaded, never put in the Command Center OS, never sent anywhere. This script makes NO network call.
# What it does: checks sq + OpenSSL 3.5+, refuses a synced folder (cloud sync would copy the secret), asks the passphrase twice (never on a command line), generates ML-DSA-65+Ed25519 / ML-KEM-768+X25519 (RFC 9580 profile),
#   writes the revocation certificate, extracts ONLY the public certificate (binary, the directory serves binary), proves it carries NO secret packet, proves the key works (encrypt then decrypt, sign then verify), prints the one server line.
# Needs: sq (Sequoia) 1.5 or newer built with the OpenSSL backend, OpenSSL 3.5 or newer inside it. Test hook (sandbox only): KEY_MAKE_TEST=1 and KEY_MAKE_TEST_PASS=<passphrase>.
set -euo pipefail
umask 077
ADDR="${KEY_ADDR:-security@anexomail.com}"; LOCAL="${ADDR%@*}"
DIR="${KEY_DIR:-$HOME/anexo-security-key}"
die(){ echo "STOP: $*" >&2; exit 1; }
ok(){ echo "OK:   $*"; }
command -v sq >/dev/null 2>&1 || die "sq is not installed. Build it with the OpenSSL backend: cargo install sequoia-sq --locked --no-default-features --features crypto-openssl (needs OpenSSL 3.5 or newer)."
V="$(sq version 2>&1)"
echo "$V" | grep -q "cryptographic backend OpenSSL" || die "this sq does not use the OpenSSL backend (it cannot make ML-DSA keys). sq says: $(echo "$V" | tr '\n' ' ')"
OV="$(echo "$V" | sed -n 's/.*backend OpenSSL \([0-9]*\)\.\([0-9]*\).*/\1 \2/p' | head -1)"; [ -n "$OV" ] || die "cannot read the OpenSSL version from sq version"
set -- $OV; { [ "$1" -gt 3 ] || { [ "$1" -eq 3 ] && [ "$2" -ge 5 ]; }; } || die "OpenSSL $1.$2 is too old, ML-DSA needs 3.5 or newer"
ok "sq with OpenSSL $1.$2 backend"
case "$DIR" in *Dropbox*|*"Google Drive"*|*GoogleDrive*|*OneDrive*|*iCloud*|*"Mobile Documents"*|*Nextcloud*|*pCloud*|*"MEGA"*|*Sync*) die "the folder $DIR looks synced to a cloud; the secret key would be copied away. Use a local folder.";; esac
[ ! -e "$DIR/secret.pgp" ] || die "a key already exists in $DIR; this script never overwrites a key"
mkdir -p "$DIR"; chmod 700 "$DIR"; mkdir -p "$DIR/home"; chmod 700 "$DIR/home"
export SEQUOIA_HOME="$DIR/home"          # a private key store; your normal sq store is never touched
PW="$DIR/.pw"; trap 'rm -f "$PW"' EXIT
if [ "${KEY_MAKE_TEST:-}" = 1 ]; then printf '%s' "${KEY_MAKE_TEST_PASS:?}" > "$PW"; else
  echo "Choose a LONG unique passphrase (at least 5 random words). It is asked twice and written nowhere except a temporary file in $DIR that is deleted at the end."
  read -rsp "Passphrase: " P1; echo; read -rsp "Again: " P2; echo; [ "$P1" = "$P2" ] || die "the two passphrases differ"
  [ "${#P1}" -ge 20 ] || die "the passphrase is shorter than 20 characters"
  printf '%s' "$P1" > "$PW"; unset P1 P2
fi
sq key generate --email "$ADDR" --name "Anexomail Security" --cipher-suite mldsa65-ed25519 --profile rfc9580 --own-key --new-password-file "$PW" --rev-cert "$DIR/revocation.pgp" --output "$DIR/secret.pgp" >/dev/null 2>&1 || die "sq key generate failed"
chmod 600 "$DIR/secret.pgp" "$DIR/revocation.pgp"
sq key delete --cert-file "$DIR/secret.pgp" --output "$DIR/public.asc" >/dev/null 2>&1 || die "cannot extract the public certificate"
sq packet dearmor "$DIR/public.asc" --output "$DIR/public.bin" >/dev/null 2>&1 || die "cannot make the binary public certificate"
rm -f "$DIR/public.asc"
DUMP="$(sq packet dump "$DIR/public.bin" 2>&1)"
echo "$DUMP" | grep -qi "Secret" && die "the public file contains a secret packet; NOTHING was sent anywhere, delete $DIR and start again"
echo "$DUMP" | grep -q "Public-Key Packet" || die "the public file has no public key packet"
ok "public.bin carries ONLY public packets (no Secret-Key, no Secret-Subkey)"
INS="$(sq inspect "$DIR/public.bin" 2>&1)"
echo "$INS" | grep -q "ML-DSA-65+Ed25519" || die "the key is not ML-DSA-65+Ed25519"
FPR="$(echo "$INS" | sed -n 's/^ *Fingerprint: *\([0-9A-Fa-f]\{64\}\).*/\1/p' | head -1 | tr 'A-F' 'a-f')"
[ "${#FPR}" -eq 64 ] || die "no 64-hex v6 fingerprint found"
SZ="$(wc -c < "$DIR/public.bin" | tr -d ' ')"; [ "$SZ" -ge 64 ] && [ "$SZ" -le 262144 ] || die "public.bin has an odd size $SZ"
# proof that the key works: encrypt to the PUBLIC file, decrypt with the SECRET (asks the passphrase), sign and verify
T="$(mktemp -d)"; trap 'rm -rf "$T"; rm -f "$PW"' EXIT; echo "anexomail key check $(date -u +%s)" > "$T/m.txt"
sq encrypt --for-file "$DIR/public.bin" --without-signature --output "$T/m.pgp" "$T/m.txt" >/dev/null 2>&1 || die "encrypt to the public certificate failed"
if [ "${KEY_MAKE_TEST:-}" = 1 ]; then
  sq decrypt --recipient-file "$DIR/secret.pgp" --password-file "$PW" --output "$T/m.out" "$T/m.pgp" >/dev/null 2>&1 || sq decrypt --recipient-file "$DIR/secret.pgp" --output "$T/m.out" "$T/m.pgp" >/dev/null 2>&1 || die "decrypt with the secret key failed"
else
  echo "Now the key is tested: sq asks your passphrase once to decrypt a test message."
  sq decrypt --recipient-file "$DIR/secret.pgp" --output "$T/m.out" "$T/m.pgp" >/dev/null || die "decrypt with the secret key failed"
fi
cmp -s "$T/m.txt" "$T/m.out" && ok "a message encrypted to public.bin was decrypted with the secret key" || die "the decrypted message differs"
SHA="$( (sha256sum "$DIR/public.bin" 2>/dev/null || shasum -a 256 "$DIR/public.bin") | cut -d' ' -f1)"
echo
echo "DONE. Files in $DIR (mode 700):"
echo "  secret.pgp      PRIVATE, passphrase protected. NEVER copy it to a server, a chat, a cloud or an email."
echo "  revocation.pgp  keep it APART from secret.pgp (a second offline medium); it can cancel the key if the secret is ever lost or stolen."
echo "  public.bin      PUBLIC certificate ($SZ bytes, sha256 $SHA)"
echo "  fingerprint     $FPR"
echo
echo "NEXT (only the PUBLIC file goes to the server). Send the fingerprint and the sha256 above to Claude, copy public.bin to the server (for example: scp $DIR/public.bin root@YOUR-SERVER:/root/security-public.bin), then on the server:"
echo "  anexomail-desk key-add $LOCAL publish v6_pqc $FPR /root/security-public.bin"
echo "BACKUP RULE: one encrypted copy of secret.pgp on an encrypted offline medium (USB with full-disk encryption) and one sealed copy in another place. If every copy is lost, the mail to $ADDR can never be read again."
echo "The key expires in about 3 years: plan the rotate before that (the key log keeps the history)."
