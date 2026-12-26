#!/usr/bin/env bash
# ANEXOMAIL AWAM, K11.1 LV-14 V14-11 = LV-12 step (a) (his 26 Dec 2026 06:29 word: "V14-11, V14-16 AND V14-17 YEH TEENO ONE GO MAIN GREEN HOGA";
# his 25 Dec 21:12 LV-12 word: "haan hai lekin storage box ka sub account ke liye nahi").
# Gives the key copy engine its OWN direct database road, with nothing in his hands:
#   1. the login role attach_vault_engine (made NOLOGIN by SQL E283) gets LOGIN and a long random password made here and kept ONLY in a root file;
#   2. the trust anchor of the database certificate is read once from the database itself over STARTTLS and saved next to it (0600);
#   3. a test connection with sslmode=verify-full (chain AND host name) asks attach_vault_direct_hello283(), which reads TLS 1.3 and the cipher itself;
#   4. /etc/anexomail/attach-vault-db.env is written (0600 root). The engine reads it on its next round (no restart).
# Idempotent: when the file exists and the road answers, it says SAME and changes nothing. Never prints the password or the full database address.
# Order of roads: the DIRECT host db.<ref>.supabase.co:5432 first (the database sees the TLS of the engine itself); the session pooler only when the
# direct host is not reachable from this server (then the database can not see the engine's TLS, the hellos stay "no TLS" and the HTTPS road keeps
# the lock doors: safe, and this script says so).
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/attvault-db-login.sh) 2>&1 | tail -12
set -uo pipefail
umask 077
ENVF="${SYNC_ENV:-/etc/anexomail/sync.env}"
OUTF="${ATTACH_VAULT_DB_ENV:-/etc/anexomail/attach-vault-db.env}"
CAF="${ATTACH_VAULT_DB_CA_FILE:-/etc/anexomail/attach-vault-db-ca.pem}"
[ -r "$ENVF" ] || { echo "FAIL: $ENVF nahi"; exit 2; }
. "$ENVF"
[ -n "${WORKING_URL:-}" ] || { echo "FAIL: WORKING_URL khali hai ($ENVF)"; exit 2; }
for c in psql openssl; do command -v "$c" >/dev/null || { echo "FAIL: $c nahi"; exit 2; }; done

# the project ref from the pooler user (postgres.<ref>) or the direct host (db.<ref>.supabase.co); nothing else of the address is kept
USERPART="$(printf '%s' "$WORKING_URL" | sed -E 's#^postgres(ql)?://([^:@/]*).*#\2#')"
HOSTPART="$(printf '%s' "$WORKING_URL" | sed -E 's#^postgres(ql)?://([^@]*@)?([^:/?]+).*#\3#')"
REF="$(printf '%s' "$USERPART" | sed -nE 's#^postgres\.([a-z0-9]{20})$#\1#p')"
[ -n "$REF" ] || REF="$(printf '%s' "$HOSTPART" | sed -nE 's#^db\.([a-z0-9]{20})\.supabase\.co$#\1#p')"
[ -n "$REF" ] || { echo "FAIL: project ref not found in WORKING_URL (user or host); nothing changed"; exit 2; }

# the role question is asked up to 4 times (the pooler can refuse a moment when it is busy); a refusal of the database itself is told as it is,
# never as "role missing" (his 26 Dec 2026 07:40 paste: a misleading FAIL line after E283 had made the role)
ROLE_OK=""; ROLE_ERR=""
for t in 1 2 3 4; do
  out="$(PGCONNECT_TIMEOUT=10 psql "$WORKING_URL" -X -Atq -c "select count(*) from pg_roles where rolname = 'attach_vault_engine'" 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ]; then ROLE_OK="$out"; break; fi
  ROLE_ERR="$(printf '%s' "$out" | head -1 | sed -E 's#postgres(ql)?://[^ ]*#<address>#g; s#(password|host)=[^ ]*#\1=<hidden>#g; s#user "[^"]*"#user <hidden>#g; s#at "[^"]*" \([^)]*\)#at <host>#g' | cut -c1-140)"; sleep 3
done
if [ -z "$ROLE_OK" ]; then echo "   KEY COPY DIRECT ROAD: the database did not answer this time ($ROLE_ERR); nothing changed, the next WEB line tries again"; exit 0; fi
[ "$ROLE_OK" = 1 ] || { echo "   KEY COPY DIRECT ROAD: waits for SQL E283 (the login role is not made yet); nothing changed"; exit 0; }

hello(){ # $1 host $2 user $3 password -> prints the hello answer
  PGPASSWORD="$3" PGCONNECT_TIMEOUT=10 psql "host=$1 port=5432 dbname=postgres user=$2 sslmode=verify-full sslrootcert=$CAF application_name=anexomail-attvault-login" \
    -X -Atq -c "select public.attach_vault_direct_hello283()::text" 2>&1 | head -1
}

# 0) already set up and answering -> SAME
if [ -r "$OUTF" ] && [ -r "$CAF" ]; then
  url="$(sed -n 's/^ATTACH_VAULT_DB_URL=//p' "$OUTF")"
  h="$(printf '%s' "$url" | sed -E 's#^postgres://[^@]*@([^:/]+).*#\1#')"; u="$(printf '%s' "$url" | sed -E 's#^postgres://([^:]+):.*#\1#')"; p="$(printf '%s' "$url" | sed -E 's#^postgres://[^:]+:([^@]+)@.*#\1#')"
  a="$(hello "$h" "$u" "$p")"
  if printf '%s' "$a" | grep -q '"ok": *true'; then
    echo "   PROOF direct road: SAME (host ${h%%.*}..., $(printf '%s' "$a" | grep -oE '"tls": *"[^"]*"|"cipher": *"[^"]*"|"direct_only": *(true|false)' | tr '\n' ' '))"
    exit 0
  fi
  echo "   direct road file exists but does not answer; making it again"
fi

# 1) which host answers from this server: the direct host first (IPv6 on Supabase unless the IPv4 add-on), else the session pooler
DIRECT="db.$REF.supabase.co"
POOLER=""
case "$HOSTPART" in *pooler.supabase.com) POOLER="$HOSTPART";; esac
chain(){ timeout 15 openssl s_client -starttls postgres -connect "$1:5432" -servername "$1" -showcerts </dev/null 2>/dev/null; }
HOST=""; USER_NAME=""
if C="$(chain "$DIRECT")" && printf '%s' "$C" | grep -q 'BEGIN CERTIFICATE'; then HOST="$DIRECT"; USER_NAME="attach_vault_engine"
elif [ -n "$POOLER" ] && C="$(chain "$POOLER")" && printf '%s' "$C" | grep -q 'BEGIN CERTIFICATE'; then HOST="$POOLER"; USER_NAME="attach_vault_engine.$REF"
else echo "FAIL: neither the direct host nor the pooler answered STARTTLS from this server; nothing changed"; exit 4; fi

# 2) the trust anchor = the TOP of the chain the database sends, and it must be a self-signed CA (the root, e.g. "Supabase Root 2021 CA"), never a
#    leaf or an intermediate; the leaf must verify up to it through the intermediates the server sent (as untrusted), with the host name
D="$(mktemp -d)"; trap 'rm -rf "$D"' EXIT
printf '%s\n' "$C" | awk '/BEGIN CERTIFICATE/{n++; buf=""} {buf=buf $0 "\n"} /END CERTIFICATE/{print buf > (dir "/c" n ".pem")}' dir="$D"
N="$(ls "$D"/c*.pem 2>/dev/null | wc -l)"
cleanup(){ rm -f "$CAF.new" "$CAF.mid"; }
[ "$N" -ge 2 ] || { cleanup; echo "FAIL: the database sent no chain to a root ($N certificate); nothing changed"; exit 4; }
cp "$D/c$N.pem" "$CAF.new"; : >"$CAF.mid"; i=2; while [ "$i" -lt "$N" ]; do cat "$D/c$i.pem" >>"$CAF.mid"; i=$((i+1)); done
SUBJ="$(openssl x509 -in "$CAF.new" -noout -subject 2>/dev/null)"; ISSU="$(openssl x509 -in "$CAF.new" -noout -issuer 2>/dev/null)"
[ "${SUBJ#subject=}" = "${ISSU#issuer=}" ] && openssl x509 -in "$CAF.new" -noout -text 2>/dev/null | grep -q "CA:TRUE" \
  || { cleanup; echo "FAIL: the top of the chain is not a self-signed root ($SUBJ); nothing changed"; exit 4; }
UNT=""; [ -s "$CAF.mid" ] && UNT="-untrusted $CAF.mid"
# shellcheck disable=SC2086
openssl verify -CAfile "$CAF.new" $UNT -verify_hostname "$HOST" "$D/c1.pem" >/dev/null 2>&1 \
  || { cleanup; echo "FAIL: the chain does not verify to its root with the host name $HOST ($SUBJ); nothing changed"; exit 4; }
mv -f "$CAF.new" "$CAF"; chmod 600 "$CAF"; rm -f "$CAF.mid"

# 3) a long random password. Only its SCRAM-SHA-256 verifier (RFC 5802 / RFC 7677, 4096 rounds, random salt) is sent to the database, through psql
#    stdin: the clear password never reaches a process list, a database log or a statement history; it stays only in the root file of step 5
PW="$(openssl rand -hex 32)"
VER="$(PW="$PW" python3 -I -c '
import os,hashlib,hmac,base64
p=os.environ["PW"].encode(); s=os.urandom(16); i=4096
k=hashlib.pbkdf2_hmac("sha256",p,s,i)
ck=hmac.new(k,b"Client Key","sha256").digest(); sk=hmac.new(k,b"Server Key","sha256").digest()
b=lambda x: base64.b64encode(x).decode()
print("SCRAM-SHA-256$%d:%s$%s:%s"%(i,b(s),b(hashlib.sha256(ck).digest()),b(sk)))')"
case "$VER" in SCRAM-SHA-256\$4096:*) ;; *) echo "FAIL: the password verifier could not be made; nothing changed"; exit 5;; esac
printf "\\set ver '%s'\nalter role attach_vault_engine login password :'ver';\n" "$VER" | psql "$WORKING_URL" -X -q -v ON_ERROR_STOP=1 >/dev/null 2>&1 \
  || { echo "FAIL: the role could not get its login (the database refused); nothing else changed"; exit 5; }
unset VER

# 4) the test: verify-full, then the database reads TLS itself
A="$(hello "$HOST" "$USER_NAME" "$PW")"
if ! printf '%s' "$A" | grep -q '"ok": *true'; then
  printf "alter role attach_vault_engine nologin;\n" | psql "$WORKING_URL" -X -q >/dev/null 2>&1
  echo "FAIL: the test connection did not answer ($(printf '%s' "$A" | tr -d '\n' | cut -c1-120)); the login was taken back"; exit 6
fi

# 5) the engine's file (0600 root); the engine reads it on its next round
TMPF="$OUTF.new"
{ echo "# K11.1 V14-11, written by attvault-db-login.sh; root only; never copy it"
  echo "ATTACH_VAULT_DB_URL=postgres://$USER_NAME:$PW@$HOST:5432/postgres"
  echo "ATTACH_VAULT_DB_CA=$CAF"; } >"$TMPF"
chmod 600 "$TMPF"; mv -f "$TMPF" "$OUTF"
unset PW
ROAD="direct host"; [ "$HOST" = "$POOLER" ] && ROAD="session pooler (the database can not see the engine's TLS here; the HTTPS road keeps the lock doors)"
echo "   PROOF direct road: ready over the $ROAD, $(printf '%s' "$A" | grep -oE '"tls": *"[^"]*"|"cipher": *"[^"]*"' | tr '\n' ' ')"
echo "   the HTTPS road loses the three lock doors by itself after 3 good hellos in 24 hours (about 30 minutes); then LV-12 step b is the last step."
