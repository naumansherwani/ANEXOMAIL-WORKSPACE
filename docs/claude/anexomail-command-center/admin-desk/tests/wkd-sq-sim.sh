#!/usr/bin/env bash
# ANEXOMAIL COMMAND CENTER OS, B12 = BL-48 KEY TRANSPARENCY, STEP G2 (30 Nov 2026): a REAL RFC 9980 client (Sequoia sq) reads a post-quantum OpenPGP certificate through the Web Key Directory.
# usage: bash docs/claude/anexomail-command-center/admin-desk/tests/wkd-sq-sim.sh       (root, in the sandbox; SQ=/path/to/sq if sq is not in /tmp/sqroot/bin)
# NEEDS sq 1.5.x built against OpenSSL 3.5 or newer (ML-DSA and ML-KEM): cargo install sequoia-sq --version 1.5.1 --locked --no-default-features --features crypto-openssl, with OPENSSL_DIR pointing at an OpenSSL 3.6 build (OPENSSL_STATIC=1).
# WHAT IT PROVES (gate B12-13):
#   1) sq makes a v6 certificate with ML-DSA-65+Ed25519 (signing) and ML-KEM-768+X25519 (encryption): the two mandatory algorithms of RFC 9980.
#   2) Only the PUBLIC part is published (the secret key never leaves the sim home, as in real life where it stays on his device) into the REAL AD45 key log as algo v6_pqc with the 64-hex v6 fingerprint.
#   3) sq network wkd search (WKD direct method over TLS) fetches it; the fingerprint is the same; the bytes equal the published cert and the RFC 9530 Content-Digest equals the cert_sha256 of the key-log leaf.
#   4) The fetched cert really works: a message encrypted to it (ML-KEM-768+X25519) is decrypted with the private key, and a signature (ML-DSA-65+Ed25519) verifies against the fetched cert.
#   5) After a revoke the directory serves nothing and sq finds nothing.
# HONEST LIMIT: the HTTPS front is the same python stand-in for the Rust door as in wkd-gpg-sim.sh (the Rust door is proven live and again with the real key at step G3). gpg cannot read this cert (it follows LibrePGP); see wkd-gpg-sim.sh.
set -u
D="$(cd "$(dirname "$0")/.." && pwd)"
export PATH="/tmp/sqroot/bin:$PATH"; SQ="${SQ:-sq}"
W="$(mktemp -d /tmp/wkdsq.XXXXXX)"; PIDF="$W/srv.pid"; fail=0
ok(){ echo "OK:   $*"; }; bad(){ echo "FAIL: $*"; fail=1; }
cleanup(){ [ -f "$PIDF" ] && kill "$(cat "$PIDF")" 2>/dev/null; sed -i '/# wkd-gpg-sim$/d' /etc/hosts 2>/dev/null; rm -f /usr/local/share/ca-certificates/wkd-gpg-sim.crt; update-ca-certificates --fresh >/dev/null 2>&1; rm -rf "$W"; }
trap cleanup EXIT
Q(){ su postgres -c "psql -X -q -At -d ad35t -v ON_ERROR_STOP=1 -c \"$1\"" 2>&1; }
command -v "$SQ" >/dev/null && command -v openssl >/dev/null && command -v python3 >/dev/null && command -v curl >/dev/null || { echo "FAIL: sq (built with OpenSSL 3.5 or newer), openssl, python3 and curl are needed"; exit 2; }
export SEQUOIA_HOME="$W/sqhome"; mkdir -p "$W/sqhome"
NOPX(){ env -u HTTPS_PROXY -u https_proxy -u ALL_PROXY -u all_proxy NO_PROXY="*" no_proxy="*" SSL_CERT_FILE="$W/ca.pem" "$@"; }

# 0) fresh scratch database with the whole AD line
pg_ctlcluster 16 main start >/dev/null 2>&1; sleep 2
su postgres -c "psql -X -q -c 'DROP DATABASE IF EXISTS ad35t WITH (FORCE)' -c 'CREATE DATABASE ad35t'" >/dev/null 2>&1 || { echo "FAIL: scratch PG16 is not available"; exit 2; }
bash "$D/tests/sim-auto.sh" >"$W/ad.log" 2>&1
for n in AD45 AD46 AD47; do grep -q "^$n: run and CHECK OK" "$W/ad.log" && ok "$n installed on the scratch database, CHECK true" || bad "$n did not install: $(grep "^$n" "$W/ad.log" | head -1)"; done
[ $fail = 0 ] || exit 1

# 1) the company address and an RFC 9980 key for it
LOC="hello"; ADDR="$LOC@anexomail.com"
"$SQ" key generate --without-password --email "$ADDR" --cipher-suite mldsa65-ed25519 --profile rfc9580 --own-key --rev-cert "$W/rev.pgp" --output "$W/secret.pgp" >"$W/gen.log" 2>&1
[ -s "$W/secret.pgp" ] || { bad "sq could not make the key: $(head -2 "$W/gen.log" | tr '\n' ' ')"; exit 1; }
"$SQ" key delete --cert-file "$W/secret.pgp" --output "$W/cert.pgp" >"$W/del.log" 2>&1
INS="$("$SQ" inspect "$W/cert.pgp" 2>&1)"
FPR="$(echo "$INS" | awk '/Fingerprint:/{print tolower($2); exit}')"
echo "$INS" | grep -q "ML-DSA-65+Ed25519" && echo "$INS" | grep -q "ML-KEM-768+X25519" && ok "sq made an RFC 9980 certificate: ML-DSA-65+Ed25519 signing and ML-KEM-768+X25519 encryption, v6 fingerprint $FPR" || { bad "the certificate lacks the RFC 9980 algorithms: $(echo "$INS" | head -6 | tr '\n' ' ')"; exit 1; }
echo "$INS" | grep -qi "Secret key" && bad "the published file still holds a secret key" || ok "the file for the directory is a certificate: no secret key inside ($(stat -c %s "$W/cert.pgp") bytes)"
[ ${#FPR} = 64 ] || { bad "the fingerprint is not 64 hex ($FPR)"; exit 1; }
# the directory serves BINARY, not armor
"$SQ" packet dearmor --help >/dev/null 2>&1; head -c 5 "$W/cert.pgp" | grep -q -- "-----" && { "$SQ" packet dearmor "$W/cert.pgp" --output "$W/cert.bin" >/dev/null 2>&1; } || cp "$W/cert.pgp" "$W/cert.bin"

# 2) publish into the real key log
R="$(Q "select desk.key_event_add('$LOC','publish','v6_pqc','$FPR','\\x$(od -An -v -tx1 "$W/cert.bin" | tr -d " \n")'::bytea)")"
[ "$R" = ok ] && ok "key log: publish accepted (algo v6_pqc, desk.key_event_add = ok)" || { bad "key log refused: $R"; exit 1; }
# AD48: the PRIVATE key of the same address must never get into the log (his law 30 Nov 2026: the secret stays on the founder device)
head -c 5 "$W/secret.pgp" | grep -q -- "-----" && "$SQ" packet dearmor "$W/secret.pgp" --output "$W/secret.bin" >/dev/null 2>&1 || cp "$W/secret.pgp" "$W/secret.bin"
R="$(Q "select desk.key_event_add('$LOC','rotate','v6_pqc','$(printf 'e%.0s' $(seq 1 64))','\\x$(od -An -v -tx1 "$W/secret.bin" | tr -d " \n")'::bytea)")"
[ "$R" = secret_key ] && ok "AD48: the real SECRET key file is refused by the door (secret_key)" || bad "AD48: the secret key was not refused: $R"
R="$(Q "select desk.key_event_add('$LOC','rotate','v6_pqc','$(printf 'e%.0s' $(seq 1 64))','\\x$(od -An -v -tx1 "$W/secret.pgp" | tr -d " \n")'::bytea)")"
case "$R" in secret_key|armored) ok "AD48: the armored secret key file is refused too ($R)";; *) bad "AD48: armored secret not refused: $R";; esac
LEAF="$(Q "select encode(cert_sha256,'hex') from desk.fadm_key_event where local_part='$LOC' and kind='publish' order by seq desc limit 1")"
GH="$(Q "select desk.wkd_hash('$LOC')")"

# 4) HTTPS front (stand-in for the Rust door): test CA, cert for anexomail.com, /etc/hosts, python server on 443 reading desk.wkd_lookup()
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 1 -subj "/CN=wkd-gpg-sim CA" -keyout "$W/ca.key" -out "$W/ca.pem" >/dev/null 2>&1
openssl req -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -subj "/CN=anexomail.com" -keyout "$W/s.key" -out "$W/s.csr" >/dev/null 2>&1
printf 'subjectAltName=DNS:anexomail.com\nbasicConstraints=CA:FALSE\nextendedKeyUsage=serverAuth\n' > "$W/ext"
openssl x509 -req -in "$W/s.csr" -CA "$W/ca.pem" -CAkey "$W/ca.key" -CAcreateserial -days 1 -extfile "$W/ext" -out "$W/s.pem" >/dev/null 2>&1
cp "$W/ca.pem" /usr/local/share/ca-certificates/wkd-gpg-sim.crt; update-ca-certificates >/dev/null 2>&1
echo "127.0.0.1 anexomail.com # wkd-gpg-sim" >> /etc/hosts
cat > "$W/srv.py" <<'PY'
import base64, hashlib, http.server, re, ssl, subprocess, sys
HASH = re.compile(r"^[ybndrfg8ejkmcpqxot1uwisza345h769]{32}$")
def lookup(h):
    out = subprocess.run(["su", "postgres", "-c", "psql -X -q -At -d ad35t -c \"select encode(desk.wkd_lookup('%s'),'hex')\"" % h], capture_output=True, text=True).stdout.strip()
    return bytes.fromhex(out) if out else None
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def send(self, code, body=b"", ctype="text/plain; charset=utf-8", extra=None):
        self.send_response(code); self.send_header("Content-Type", ctype); self.send_header("Content-Length", str(len(body))); self.send_header("Access-Control-Allow-Origin", "*"); self.send_header("X-Content-Type-Options", "nosniff")
        for k, v in (extra or {}).items(): self.send_header(k, v)
        self.end_headers(); self.wfile.write(body)
    def do_GET(self):
        p = self.path.split("?")[0]; pre = "/.well-known/openpgpkey/"
        if not p.startswith(pre): return self.send(404)
        r = p[len(pre):]
        if r == "policy": return self.send(200)
        m = r.startswith("hu/") and r[3:]
        if not m or not HASH.match(m): return self.send(404)
        c = lookup(m)
        if c is None: return self.send(404)
        d = "sha-256=:" + base64.b64encode(hashlib.sha256(c).digest()).decode() + ":"
        self.send(200, c, "application/octet-stream", {"Content-Digest": d})
s = http.server.ThreadingHTTPServer(("127.0.0.1", 443), H)
x = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); x.minimum_version = ssl.TLSVersion.TLSv1_2; x.load_cert_chain(sys.argv[1], sys.argv[2]); s.socket = x.wrap_socket(s.socket, server_side=True)
s.serve_forever()
PY
python3 "$W/srv.py" "$W/s.pem" "$W/s.key" & echo $! > "$PIDF"; sleep 2
U="https://anexomail.com/.well-known/openpgpkey"
CODE="$(curl -s --noproxy "*" -w '%{http_code}' --cacert "$W/ca.pem" -D "$W/hd" -o "$W/got.bin" "$U/hu/$GH")"; [ "$CODE" = 200 ] && ok "key answer: 200" || bad "key answer is $CODE"
DG="$(tr -d '\r' < "$W/hd" | awk -F': ' 'tolower($1)=="content-digest"{print $2}')"
WANT="sha-256=:$(openssl dgst -sha256 -binary "$W/got.bin" | base64):"
[ "$DG" = "$WANT" ] && ok "Content-Digest matches the served bytes ($DG)" || bad "Content-Digest differs: '$DG' vs '$WANT'"
[ "$(sha256sum "$W/got.bin" | cut -d' ' -f1)" = "$LEAF" ] && ok "the served bytes hash to cert_sha256 of the key-log leaf row ($LEAF)" || bad "served bytes do not match the leaf row"
cmp -s "$W/got.bin" "$W/cert.bin" && ok "served bytes are exactly the published certificate" || bad "served bytes differ from the published certificate"

# 3) the REAL client: sq finds the cert by address through the directory (WKD, TLS)
NOPX "$SQ" network wkd search --output "$W/found.pgp" "$ADDR" >"$W/srch.log" 2>&1
GOT="$("$SQ" inspect "$W/found.pgp" 2>/dev/null | awk '/Fingerprint:/{print tolower($2); exit}')"
[ "$GOT" = "$FPR" ] && ok "sq network wkd search found $ADDR through the directory, same fingerprint $GOT" || bad "sq did not find the key (got '$GOT'): $(head -4 "$W/srch.log" | cut -c1-160 | tr "\n" " ")"

# 4) the fetched cert really works: encrypt (ML-KEM-768+X25519) and sign (ML-DSA-65+Ed25519)
echo "Anexomail post-quantum test message" > "$W/msg.txt"
"$SQ" encrypt --for-file "$W/found.pgp" --without-signature --output "$W/msg.pgp" "$W/msg.txt" >"$W/enc.log" 2>&1
"$SQ" decrypt --recipient-file "$W/secret.pgp" --output "$W/msg.out" "$W/msg.pgp" >"$W/dec.log" 2>&1
cmp -s "$W/msg.txt" "$W/msg.out" && ok "a message encrypted to the FETCHED certificate was decrypted with the private key (ML-KEM-768+X25519 works end to end)" || bad "encrypt/decrypt failed: $(cat "$W/enc.log" "$W/dec.log" | head -4 | cut -c1-160 | tr "\n" " ")"
"$SQ" sign --signer-file "$W/secret.pgp" --signature-file "$W/msg.sig" "$W/msg.txt" >"$W/sig.log" 2>&1
"$SQ" verify --signer-file "$W/found.pgp" --signature-file "$W/msg.sig" "$W/msg.txt" >"$W/ver.log" 2>&1 && ok "a signature (ML-DSA-65+Ed25519) verifies against the FETCHED certificate" || bad "sign/verify failed: $(cat "$W/sig.log" "$W/ver.log" | head -4 | cut -c1-160 | tr "\n" " ")"

# 5) revoke: the directory serves nothing, sq finds nothing
R="$(Q "select desk.key_event_add('$LOC','revoke','v6_pqc','$FPR','\\x$(od -An -v -tx1 "$W/cert.bin" | tr -d " \n")'::bytea)")"
[ "$R" = ok ] && ok "key log: revoke accepted" || bad "revoke refused: $R"
NOPX "$SQ" network wkd search --output "$W/gone.pgp" "$ADDR" >/dev/null 2>&1 && [ -s "$W/gone.pgp" ] && bad "sq still found a revoked key" || ok "after the revoke the directory serves nothing, sq finds nothing"
LEN="$(Q "select count(*) from desk.fadm_key_event where local_part='$LOC'")"; [ "$LEN" = 2 ] && ok "the key log keeps both events (append-only: publish, revoke)" || bad "key log holds $LEN events"

[ $fail = 0 ] && echo "WKD SQ SIM: ALL OK" || { echo "WKD SQ SIM: FAILED"; exit 1; }
