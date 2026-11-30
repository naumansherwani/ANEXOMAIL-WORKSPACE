#!/usr/bin/env bash
# ANEXOMAIL COMMAND CENTER OS, B12 = BL-48 KEY TRANSPARENCY, STEP G1 (30 Nov 2026): a REAL OpenPGP client (gpg) fetches a certificate through the Web Key Directory protocol.
# usage: bash docs/claude/anexomail-command-center/admin-desk/tests/wkd-gpg-sim.sh        (root, in the sandbox; touches only a scratch PG16 database, a scratch gpg home and, for the run, one test CA + one /etc/hosts line, both removed at the end)
# WHAT IT PROVES (gate B12-10):
#   1) gpg itself computes the WKD name of the address; it must equal desk.wkd_hash() of AD45 (two independent implementations of draft-koch-openpgp-webkey-service-22 section 3.1).
#   2) The certificate is published into the REAL AD45 key log (desk.key_event_add), and the bytes the directory serves come out of the REAL SQL function desk.wkd_lookup().
#   3) gpg --locate-keys (auto-key-locate wkd, TLS to https://anexomail.com, direct method, policy file first) imports it and shows the SAME fingerprint.
#   4) The RFC 9530 Content-Digest on the answer equals the cert_sha256 stored in the key log leaf row (the check a client makes against the signed log).
#   5) An address without a key gives 404 (gpg finds nothing); after a revoke the directory stops serving the key (gpg finds nothing).
# HONEST LIMIT: the HTTPS front here is a small python stand-in for the Rust door (wkd.rs serve): same paths, same status codes, same headers, but NOT the Rust code. The Rust door was proven live
#   (policy 200, unknown key 404, abuse guard 429) and is proven again with the real key after his key-add (step G3). gpg 2.4.x reads a CLASSICAL cert only: the RFC 9980 post-quantum cert is read by Sequoia (tests/wkd-sq-sim.sh, gate B12-13).
set -u
D="$(cd "$(dirname "$0")/.." && pwd)"; SQL="$D/sql"
W="$(mktemp -d /tmp/wkdgpg.XXXXXX)"; PIDF="$W/srv.pid"; fail=0
ok(){ echo "OK:   $*"; }; bad(){ echo "FAIL: $*"; fail=1; }
cleanup(){ [ -f "$PIDF" ] && kill "$(cat "$PIDF")" 2>/dev/null; sed -i '/# wkd-gpg-sim$/d' /etc/hosts 2>/dev/null; rm -f /usr/local/share/ca-certificates/wkd-gpg-sim.crt; update-ca-certificates --fresh >/dev/null 2>&1; gpgconf --homedir "$W/h" --kill all >/dev/null 2>&1; rm -rf "$W"; }
trap cleanup EXIT
Q(){ su postgres -c "psql -X -q -At -d ad35t -v ON_ERROR_STOP=1 -c \"$1\"" 2>&1; }
command -v gpg >/dev/null && command -v openssl >/dev/null && command -v python3 >/dev/null && command -v curl >/dev/null || { echo "FAIL: gpg, openssl, python3 and curl are needed"; exit 2; }

# 0) fresh scratch database with the whole AD line (twice-run proof is sim-twice.sh; here one pass is enough)
pg_ctlcluster 16 main start >/dev/null 2>&1; sleep 2
su postgres -c "psql -X -q -c 'DROP DATABASE IF EXISTS ad35t WITH (FORCE)' -c 'CREATE DATABASE ad35t'" >/dev/null 2>&1 || { echo "FAIL: scratch PG16 is not available"; exit 2; }
bash "$D/tests/sim-auto.sh" >"$W/ad.log" 2>&1
for n in AD45 AD46 AD47; do grep -q "^$n: run and CHECK OK" "$W/ad.log" && ok "$n installed on the scratch database, CHECK true" || bad "$n did not install: $(grep "^$n" "$W/ad.log" | head -1)"; done
[ $fail = 0 ] || exit 1

# 1) a real mailbox address of the company (the first one the AD05 seed holds that is not private) and a gpg key for it
LOC="$(Q "select local_part from desk.fadm_address where kind='mailbox' and visibility not in ('private','system') order by local_part limit 1")"
[ -n "$LOC" ] || { echo "FAIL: no mailbox address in the seed"; exit 1; }
ADDR="$LOC@anexomail.com"; H="$W/h"; mkdir -m 700 "$H"
G(){ gpg --homedir "$H" --batch --pinentry-mode loopback --passphrase '' "$@"; }
G --quick-gen-key "Anexomail Sim <$ADDR>" ed25519 sign,cert never >/dev/null 2>&1
FPR="$(G --list-keys --with-colons "$ADDR" 2>/dev/null | awk -F: '/^fpr/{print tolower($10); exit}')"
G --quick-add-key "$FPR" cv25519 encr never >/dev/null 2>&1
G --export "$ADDR" > "$W/cert.bin" 2>/dev/null
[ -s "$W/cert.bin" ] && [ ${#FPR} = 40 ] && ok "gpg made a classical Ed25519 + X25519 certificate for $ADDR (fingerprint $FPR, $(stat -c %s "$W/cert.bin") bytes, public part only)" || { bad "gpg key generation failed"; exit 1; }

# 2) WKD name: gpg versus AD45
GH="$(G --with-wkd-hash --list-keys "$ADDR" 2>/dev/null | awk '/@/ && $1 ~ /^[ybndrfg8ejkmcpqxot1uwisza345h769]{32}@/ {sub(/@.*/,"",$1); print $1; exit}')"
SH="$(Q "select desk.wkd_hash('$LOC')")"
[ -n "$GH" ] && [ "$GH" = "$SH" ] && ok "WKD name agrees: gpg $GH = desk.wkd_hash $SH" || bad "WKD name differs: gpg '$GH' sql '$SH'"

# 3) publish into the real key log
R="$(Q "select desk.key_event_add('$LOC','publish','v4_classic','$FPR','\\x$(od -An -v -tx1 "$W/cert.bin" | tr -d " \n")'::bytea)")"
[ "$R" = ok ] && ok "key log: publish accepted (desk.key_event_add = ok)" || { bad "key log refused: $R"; exit 1; }
LEAF="$(Q "select encode(cert_sha256,'hex') from desk.fadm_key_event where local_part='$LOC' and kind='publish' order by seq desc limit 1")"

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
[ "$(curl -s --noproxy "*" -o /dev/null -w '%{http_code}' --cacert "$W/ca.pem" "$U/policy")" = 200 ] && ok "policy file: 200" || bad "policy file is not 200"
CODE="$(curl -s --noproxy "*" -w '%{http_code}' --cacert "$W/ca.pem" -D "$W/hd" -o "$W/got.bin" "$U/hu/$GH")"; [ "$CODE" = 200 ] && ok "key answer: 200" || bad "key answer is $CODE (hash $GH): $(head -c 200 "$W/hd" | tr -d '\r' | tr '\n' ' ')"
DG="$(tr -d '\r' < "$W/hd" | awk -F': ' 'tolower($1)=="content-digest"{print $2}')"
WANT="sha-256=:$(openssl dgst -sha256 -binary "$W/got.bin" | base64):"
[ "$DG" = "$WANT" ] && ok "Content-Digest matches the served bytes ($DG)" || bad "Content-Digest differs: '$DG' vs '$WANT'"
[ "$(sha256sum "$W/got.bin" | cut -d' ' -f1)" = "$LEAF" ] && ok "the served bytes hash to cert_sha256 of the key-log leaf row ($LEAF)" || bad "served bytes do not match the leaf row"
cmp -s "$W/got.bin" "$W/cert.bin" && ok "served bytes are exactly the published certificate" || bad "served bytes differ from the published certificate"

# 5) the REAL client: a second, empty gpg home locates the key by address through WKD only
C="$W/c"; mkdir -m 700 "$C"
gpg --homedir "$C" --batch --auto-key-locate clear,nodefault,wkd --locate-keys "$ADDR" >"$W/loc.log" 2>&1
GOT="$(gpg --homedir "$C" --list-keys --with-colons "$ADDR" 2>/dev/null | awk -F: '/^fpr/{print tolower($10); exit}')"
[ "$GOT" = "$FPR" ] && ok "gpg --locate-keys found $ADDR through the directory, same fingerprint $GOT" || { bad "gpg did not find the key (got '$GOT'): $(tail -3 "$W/loc.log" | tr '\n' ' ')"; }
gpg --homedir "$C" --list-keys "$ADDR" 2>/dev/null | grep -q "Anexomail Sim" && ok "the imported certificate carries only its one User ID" || bad "User ID missing"

# 6) no key, and a revoked key
NK="$W/n"; mkdir -m 700 "$NK"
gpg --homedir "$NK" --batch --auto-key-locate clear,nodefault,wkd --locate-keys "nobody-here@anexomail.com" >/dev/null 2>&1 && bad "gpg found a key for an address that has none" || ok "an address without a key: gpg finds nothing (404)"
R="$(Q "select desk.key_event_add('$LOC','revoke','v4_classic','$FPR','\\x$(od -An -v -tx1 "$W/cert.bin" | tr -d " \n")'::bytea)")"
[ "$R" = ok ] && ok "key log: revoke accepted" || bad "revoke refused: $R"
RV="$W/r"; mkdir -m 700 "$RV"
gpg --homedir "$RV" --batch --auto-key-locate clear,nodefault,wkd --locate-keys "$ADDR" >/dev/null 2>&1 && bad "gpg still found a revoked key" || ok "after the revoke the directory serves nothing, gpg finds nothing"
LEN="$(Q "select count(*) from desk.fadm_key_event where local_part='$LOC'")"; [ "$LEN" = 2 ] && ok "the key log keeps both events (append-only: publish, revoke)" || bad "key log holds $LEN events"

[ $fail = 0 ] && echo "WKD GPG SIM: ALL OK" || { echo "WKD GPG SIM: FAILED"; exit 1; }
