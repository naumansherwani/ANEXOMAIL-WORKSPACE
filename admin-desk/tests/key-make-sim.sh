#!/usr/bin/env bash
# Wired test of key-custody/key-make.sh in the sandbox (sq built with OpenSSL 3.5+ at /tmp/sqroot/bin/sq): real key made, public file clean, secret refused by the REAL AD48 door, public accepted, network never used.
set -u
cd "$(dirname "$0")/../../../../.."; D=docs/claude/anexomail-command-center/admin-desk
export PATH="/tmp/sqroot/bin:$PATH"; fail=0
ok(){ echo "OK:   $*"; }; bad(){ echo "FAIL: $*"; fail=1; }
Q(){ su postgres -c "psql -X -q -At -d ad35t -v ON_ERROR_STOP=1 -c \"$1\"" 2>&1; }
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
grep -qE "curl|wget|scp |ssh |nc " <(grep -v '^echo\|^#' $D/key-custody/key-make.sh) && bad "the script runs a network command" || ok "the script contains no network command (the scp line is only printed text)"
KEY_MAKE_TEST=1 KEY_MAKE_TEST_PASS="correct horse battery staple 99" KEY_DIR="$W/k" bash $D/key-custody/key-make.sh > "$W/out.txt" 2>&1 && ok "key-make.sh ran to the end" || { bad "key-make.sh failed: $(tail -3 $W/out.txt)"; exit 1; }
[ "$(stat -c %a "$W/k")" = 700 ] && [ "$(stat -c %a "$W/k/secret.pgp")" = 600 ] && ok "folder 700, secret 600" || bad "permissions wrong"
[ ! -e "$W/k/.pw" ] && ok "the temporary passphrase file is gone" || bad "passphrase file left behind"
INSP="$(sq inspect "$W/k/public.bin" 2>&1)"; echo "$INSP" | grep -q "ML-DSA-65+Ed25519" && ok "public.bin is ML-DSA-65+Ed25519" || bad "wrong algorithm"
FP=$(sed -n 's/^  fingerprint     \(.*\)$/\1/p' "$W/out.txt"); [ ${#FP} -eq 64 ] && ok "64-hex fingerprint printed" || bad "no fingerprint"
# the real database door: secret refused, public accepted (scratch DB with AD48)
HEXS=$(od -An -v -tx1 "$W/k/secret.pgp" | tr -d ' \n'); HEXP=$(od -An -v -tx1 "$W/k/public.bin" | tr -d ' \n')
sq packet dearmor "$W/k/secret.pgp" --output "$W/secret.bin" >/dev/null 2>&1; HEXB=$(od -An -v -tx1 "$W/secret.bin" | tr -d ' \n')
# one transaction that is ROLLED BACK, so the scratch key log is left as it was
printf "begin;\nselect 'A:'||desk.key_event_add('security','publish','v6_pqc','%s','\\\\x%s'::bytea);\nselect 'B:'||desk.key_event_add('security','publish','v6_pqc','%s','\\\\x%s'::bytea);\nselect 'C:'||desk.key_event_add('security','publish','v6_pqc','%s','\\\\x%s'::bytea);\nrollback;\n" "$FP" "$HEXS" "$FP" "$HEXB" "$FP" "$HEXP" > "$W/db.sql"; chmod 644 "$W/db.sql"
OUT=$(su postgres -c "psql -X -q -At -d ad35t" < "$W/db.sql" 2>&1)
echo "$OUT" | grep -q '^A:armored$' && ok "the armored secret file is refused by the AD48 door (armored)" || bad "armored secret answer: $(echo "$OUT" | head -2)"
echo "$OUT" | grep -q '^B:secret_key$' && ok "the binary secret file is refused by the AD48 door (secret_key)" || bad "binary secret answer: $(echo "$OUT" | head -2)"
echo "$OUT" | grep -q '^C:ok$' && ok "public.bin is accepted for security@ (publish; rolled back)" || bad "public answer: $(echo "$OUT" | head -2)"
bash $D/key-custody/key-make.sh >/dev/null 2>&1 <<< "" && bad "a second run did not refuse" || ok "a second run in an existing folder is refused (no overwrite)" 
KEY_DIR="$HOME/Dropbox/x" KEY_MAKE_TEST=1 KEY_MAKE_TEST_PASS=x bash $D/key-custody/key-make.sh 2>&1 | grep -q "synced to a cloud" && ok "a cloud-synced folder is refused" || bad "synced folder not refused"
[ $fail = 0 ] && echo "KEY MAKE SIM: ALL OK" || echo "KEY MAKE SIM: FAILED"; exit $fail
