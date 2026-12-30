#!/usr/bin/env bash
# ANEXOMAIL AWAM, K11.1 LV-14 V14-11 = LV-12 step (a) (his 26 Dec 2026 06:29 word: "V14-11, V14-16 AND V14-17 YEH TEENO ONE GO MAIN GREEN HOGA";
# his 25 Dec 21:12 LV-12 word: "haan hai lekin storage box ka sub account ke liye nahi").
# Gives the key copy engine its OWN direct database road, with nothing in his hands:
#   1. the login role attach_vault_engine (made NOLOGIN by SQL E283) gets LOGIN and a long random password made here and kept ONLY in a root file;
#   2. the trust anchor of the database certificate is read once from the database itself over STARTTLS and saved next to it (0600);
#   3. a test connection with sslmode=verify-full (chain AND host name) asks attach_vault_direct_hello283(), which reads TLS 1.3 and the cipher itself;
#   4. /etc/anexomail/attach-vault-db.env is written (0600 root). The engine reads it on its next round (no restart).
# 30 Dec 2026, root fix after the live loop of that day: the managed database shuts out a server address for 30 minutes after two wrong passwords
# ("Connection refused"). The old script then went over the pooler, counted its answer as a failure and took a working login away; the engine kept
# knocking with the old password, so the address was shut out again and again. Now: a road that is only shut for a moment changes NOTHING; a login
# that is really gone gets a new password over the working admin road, and the engine finds it by itself when the database opens again; when a login
# is taken back the engine's file goes too, so nobody knocks with a dead password. The pooler is never used: the database can not see the TLS there.
# Idempotent: when the file exists and the road answers, it says SAME and changes nothing. Never prints the password or the full database address.
# Road: ONLY the direct host db.<ref>.supabase.co:5432, because there the database sees the TLS of the engine itself.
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
    -X -Atq -c "select public.attach_vault_direct_hello283()::text" 2>&1 | tr '\n' ' '
}
# what an answer means: good | rule (the database answered and said no) | login (this password is refused) | shut (the road is closed or slow, nothing is wrong with the login)
kind(){ case "$1" in
  *'"ok": true'*|*'"ok":true'*) echo good;; *'"ok": false'*|*'"ok":false'*) echo rule;;
  *"password authentication failed"*|*"not permitted to log in"*|*"no password supplied"*) echo login;; *) echo shut;; esac; }
plain(){ printf '%s' "$1" | sed -E 's#(server|host) (at )?"[^"]*"( \([^)]*\))?#the database#g; s#user "[^"]*"#this login#g; s#[0-9a-f]*:[0-9a-f:]{6,}##g; s#[0-9]+(\.[0-9]+){3}##g; s#  +# #g' | cut -c1-150; }
DIRECT="db.$REF.supabase.co"
CAN="$(PGCONNECT_TIMEOUT=10 psql "$WORKING_URL" -X -Atq -c "select rolcanlogin from pg_roles where rolname = 'attach_vault_engine'" 2>/dev/null)"

# 0) already set up: SAME when it answers; when the road is only shut, everything stays as it is; only a dead login is made again
if [ -r "$OUTF" ] && [ -r "$CAF" ]; then
  url="$(sed -n 's/^ATTACH_VAULT_DB_URL=//p' "$OUTF")"
  h="$(printf '%s' "$url" | sed -E 's#^postgres://[^@]*@([^:/]+).*#\1#')"; u="$(printf '%s' "$url" | sed -E 's#^postgres://([^:]+):.*#\1#')"; p="$(printf '%s' "$url" | sed -E 's#^postgres://[^:]+:([^@]+)@.*#\1#')"
  if [ "$h" = "$DIRECT" ] && [ "$CAN" = t ]; then
    for t in 1 2 3; do
      a="$(hello "$h" "$u" "$p")"; k="$(kind "$a")"
      [ "$k" = shut ] || break   # a refused password is never sent a second time
      [ "$t" = 3 ] || sleep "${ROAD_WAIT:-5}"
    done
    case "$k" in
      good) echo "   PROOF direct road: SAME (host ${h%%.*}..., $(printf '%s' "$a" | grep -oE '"tls": *"[^"]*"|"cipher": *"[^"]*"|"direct_only": *(true|false)' | tr '\n' ' '))"; exit 0;;
      shut) echo "   KEY COPY DIRECT ROAD: shut for the moment ($(plain "$a")); login and password kept, nothing changed, the engine tries again by itself"; exit 0;;
    esac
  fi
  echo "   KEY COPY DIRECT ROAD: the login is not valid any more; making a new one"
fi

# 1) the direct host. When it is shut now and the trust anchor of this same host is already here, the new password is still made over the admin road:
#    the engine finds it in its file and opens the road by itself as soon as the database lets this address in again
chain(){ timeout 15 openssl s_client -starttls postgres -connect "$1:5432" -servername "$1" -showcerts </dev/null 2>/dev/null; }
HOST="$DIRECT"; USER_NAME="attach_vault_engine"; SHUT=""
C="$(chain "$DIRECT")"
if ! printf '%s' "$C" | grep -q 'BEGIN CERTIFICATE'; then
  if [ "${h:-}" = "$DIRECT" ] && [ -s "$CAF" ]; then SHUT=1
  else echo "   KEY COPY DIRECT ROAD: the database host did not answer this server yet; nothing changed, the next WEB line tries again"; exit 0; fi
fi

if [ -z "$SHUT" ]; then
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
fi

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

# 4) the test: verify-full, then the database reads TLS itself. Shut for the moment = the new password is kept; only a real no takes the login back
if [ -n "$SHUT" ]; then A=""; K=shut
else for t in 1 2 3; do A="$(hello "$HOST" "$USER_NAME" "$PW")"; K="$(kind "$A")"; [ "$K" = shut ] || break; [ "$t" = 3 ] || sleep "${ROAD_WAIT:-5}"; done; fi
if [ "$K" = rule ] || [ "$K" = login ]; then
  printf "alter role attach_vault_engine nologin;\n" | psql "$WORKING_URL" -X -q >/dev/null 2>&1
  [ -e "$OUTF" ] && mv -f "$OUTF" "$OUTF.off"   # nobody knocks with a dead password
  echo "FAIL: the database said no ($(plain "$A")); the login was taken back"; exit 6
fi

# 5) the engine's file (0600 root); the engine reads it on its next round
TMPF="$OUTF.new"
{ echo "# K11.1 V14-11, written by attvault-db-login.sh; root only; never copy it"
  echo "ATTACH_VAULT_DB_URL=postgres://$USER_NAME:$PW@$HOST:5432/postgres"
  echo "ATTACH_VAULT_DB_CA=$CAF"; } >"$TMPF"
chmod 600 "$TMPF"; mv -f "$TMPF" "$OUTF"
unset PW
if [ "$K" = good ]; then
  echo "   PROOF direct road: ready over the direct host, $(printf '%s' "$A" | grep -oE '"tls": *"[^"]*"|"cipher": *"[^"]*"' | tr '\n' ' ')"
else
  echo "   KEY COPY DIRECT ROAD: new login saved; the database keeps this address shut for up to 30 minutes, then the engine opens the road by itself"
fi
