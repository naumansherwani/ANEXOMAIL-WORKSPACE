#!/usr/bin/env bash
# K11.4 WIMSE ATTACK RUN (his 28 Dec 2026 00:49 word: "HACKER WALAY HARDEST DUNYA KE HAMLE KERO"). SANDBOX ONLY, never his server.
# It starts the REAL engine binary and the REAL witness binary against a scratch PostgreSQL that carries the real SQL E286, then attacks them:
# forged marks, stolen and edited identities, alg none, two tagged signatures, swapped signatures, replay (40 at once), body and header bombs,
# SQL text in names, a withdrawn identity, a flood, identity-door brute force, the downgrade (a fake engine that answers 404), an answer changed
# on the way back, the old token after the move, a race on the move, a retired witness. Exit 0 only when every attack was refused.
# The run installs the SQL E286 of the repo ITSELF into a fresh copy of the base database, takes the SHA-256 of every mesh file BEFORE the first
# attack and writes a receipt only if no file changed until the end and both binaries are newer than their sources: the receipt can never
# speak for bytes that were not attacked.
# Usage: run.sh <engine binary> <witness binary> <base scratch database WITHOUT E286> <work folder> <checkout engine binary>
set -u
ENG="$1"; WIT="$2"; BASE="$3"; D="$4"; PAY="$5"; HERE="$(cd "$(dirname "$0")" && pwd)"; FAILS=0; PASSES=0
ROOT="$(cd "$HERE/../../../.." && pwd)"; DB="${BASE}_wimse_attack"
MESH="server/rust/wimse2_core.rs server/rust/wimse2_http.rs server/rust/wimse2_glue.rs server/rust/orghead_glue.rs server/rust/orghead_sig.rs server/org-witness/src/main.rs docs/cursor-work/sql/E286_wimse_workload_mesh.sql server/rust/billx_glue.rs server/rust/polar-payment/main.rs server/rust/polar-payment/meshcheck.rs server/rust/polar-payment/intentcheckout.rs"
seal() { ( cd "$ROOT" && sha256sum $MESH ); }
SEAL_BEFORE="$(seal)" || { echo "FAIL | a mesh file is missing"; exit 2; }
for f in server/rust/wimse2_core.rs server/rust/wimse2_http.rs server/rust/orghead_sig.rs server/org-witness/src/main.rs; do [ "$ROOT/$f" -nt "$WIT" ] && { echo "FAIL | the witness binary is older than $f: build it again"; exit 2; }; done
for f in server/rust/wimse2_core.rs server/rust/wimse2_http.rs server/rust/wimse2_glue.rs server/rust/orghead_glue.rs server/rust/orghead_sig.rs; do [ "$ROOT/$f" -nt "$ENG" ] && { echo "FAIL | the engine binary is older than $f: build it again"; exit 2; }; done
su postgres -c "dropdb --if-exists $DB" >/dev/null 2>&1; su postgres -c "createdb -T $BASE $DB" || { echo "FAIL | cannot copy the base database $BASE"; exit 2; }
say() { echo "$1 | $2 | $3"; if [ "$1" = PASS ]; then PASSES=$((PASSES+1)); else FAILS=$((FAILS+1)); fi; }
# a program left running on one of our test ports would answer in place of the one this run starts: refuse to run at all
for port in 34400 3200 54386 54400 3202 3203 3204; do (exec 3<>/dev/tcp/127.0.0.1/$port) 2>/dev/null && { echo "FAIL | port $port is already in use: stop that test program first"; exit 2; }; done
rm -rf "$D"; mkdir -p "$D/wimse" "$D/wit"
exec > >(tee "$D/run.log") 2>&1   # the whole run is kept as evidence; report.py makes the PDF from it
su postgres -c "psql -X -q -v ON_ERROR_STOP=1 -1 -d $DB -f -" < "$ROOT/docs/cursor-work/sql/E286_wimse_workload_mesh.sql" > "$D/sql.log" 2>&1
grep -o "E286 selftest: [0-9]* facts, [0-9]* refusals.*" "$D/sql.log" | head -1
grep -q "E286 selftest passed (data part: run)" "$D/sql.log" || { echo "FAIL | SQL E286 did not install or its selftest did not pass"; grep -i error "$D/sql.log" | head -3; exit 2; }
echo "SQL CHECK: $(su postgres -c "psql -X -At -d $DB -f -" < "$ROOT/docs/cursor-work/sql/CHECK_E286.sql" | grep -c '|OK') rows OK, $(su postgres -c "psql -X -At -d $DB -f -" < "$ROOT/docs/cursor-work/sql/CHECK_E286.sql" | grep -c '|FAIL') FAIL"
echo "RUN $(date -u +%Y-%m-%dT%H:%M:%SZ) engine_sha256=$(sha256sum "$ENG" | cut -c1-64) witness_sha256=$(sha256sum "$WIT" | cut -c1-64) postgresql=$(su postgres -c "psql -X -At -d $DB -c 'show server_version'" | cut -d' ' -f1)"
# the REAL checkout engine, with no payment company token (it can call nobody) and a throw-away pcp key
printf '0123456789abcdef0123456789abcdef0123' > "$D/pcp.key"; mkdir -p "$D/wal"
( cd "$D" && exec env -i PATH="$PATH" DATABASE_URL=postgres://x:x@127.0.0.1:1/x WAL_DIR="$D/wal" PCP_KEY_FILE="$D/pcp.key" PCP_PAUSE_DIR="$D" PORT=34400 WIMSE_MESH_PUB="$D/wimse/mesh.pub" WIMSE_ISSUER_PUB="$D/wimse/issuer.pub" "$PAY" >"$D/pay.log" 2>&1 ) & PPID2=$!
python3 "$HERE/wimse_stub.py" "$DB" 54386 "$D/stub.log" >"$D/stub.err" 2>&1 & STUB=$!
( cd "$D" && SUPABASE4_URL=http://127.0.0.1:54386 SUPABASE4_SERVICE_ROLE_KEY=test WIMSE_DIR="$D/wimse" POLAR_ENGINE_URL=http://127.0.0.1:34400 PCP_KEY_FILE="$D/pcp.key" WIMSE_AUDIT=off TECHWATCH=off MAIL_RETENTION_TIMER=off ATTACH_VAULT_ENGINE=off exec "$ENG" >"$D/engine.log" 2>&1 ) & EPID=$!
trap 'kill $STUB $EPID $PPID2 2>/dev/null; pkill -f "$HERE/proxy.py" 2>/dev/null' EXIT
sleep 7
export ORG_WITNESS_NAME=w-e2e.anexomail.com ORG_WITNESS_KIND=own_server ORG_WITNESS_HOST=w-e2e.anexomail.com ORG_WITNESS_STATE="$D/wit" ORG_WITNESS_API=http://127.0.0.1:3200
"$WIT" init >"$D/reg.json"
python3 - "$D/reg.json" "$DB" <<'PY'
import json,subprocess,sys
r=json.load(open(sys.argv[1]))
sql=f"""set anexo.e286_install='on';
insert into public.org_witnesses224 (witness,kind,host,key_fp,ed_pub,pq_pub) values ('{r['witness']}','{r['kind']}','{r['host']}','{r['key_fp']}','{r['ed_pub']}','{r['pq_pub']}');
select public.org_witness_token_issue225('{r['witness']}','{r['token_sha512']}');
update public.wimse_doors286 set move_proofs=3, move_seconds=0, coalesce_seconds=0 where door like '%.witness.%';"""
subprocess.run(["su","postgres","-c",f"psql -X -At -d {sys.argv[2]}"],input=sql,capture_output=True,text=True)
PY
q() { su postgres -c "psql -X -At -d $DB -c \"$1\""; }
TOK="$(cat "$D/wit/token")"
call() { curl -s -m 8 -o /dev/null -w "%{http_code}" -XPOST localhost:3200/rpc/org.witness.feed -H 'content-type: application/json' -H "x-witness: w-e2e.anexomail.com" "$@" -d '{"input":{"limit":1}}'; }
c="$(call -H "x-witness-token: $TOK")"; [ "$c" = 200 ] && say PASS "B1 the old token before the move still works" "$c" || say FAIL "B1 the old token before the move" "$c"
c="$(call -H 'x-wimse-proven: w-e2e.anexomail.com|00')"; [ "$c" = 401 ] && say PASS "B2 forged proven mark without a token" "$c" || say FAIL "B2 forged proven mark" "$c"
c="$(call -H 'workload-identity-token: a.b.c' -H "x-witness-token: $TOK")"; [ "$c" = 401 ] && say PASS "B3 a garbage identity is not rescued by a good token" "$c" || say FAIL "B3 garbage identity" "$c"
"$WIT" once >/dev/null 2>&1
[ -s "$D/wit/wimse-pin.json" ] && say PASS "B4 the witness got its identity and pinned the engine keys" "pin file written" || say FAIL "B4 identity" "no pin file"
python3 "$HERE/proxy.py" 3204 hold "$D/hold.log" & sleep 1
for i in 1 2 3; do ORG_WITNESS_API=http://127.0.0.1:3204 "$WIT" once >/dev/null 2>&1; done
python3 "$HERE/hack.py" "$D" "$DB" | tee "$D/hack.out" | grep -E "^(PASS|FAIL) " ; HACK_RC=${PIPESTATUS[0]}; FAILS=$((FAILS + $(grep -c '^FAIL ' "$D/hack.out")))
# AUDIT 28 Dec: a script that stops in the middle is a failure, never a shorter success
[ "$HACK_RC" = 0 ] && grep -q '^FAILS:' "$D/hack.out" || say FAIL "H0 the attack script did not run to its end" "exit $HACK_RC"
sleep 61   # the identity door brake of the brute-force test opens again
"$WIT" once >/dev/null 2>&1; "$WIT" once >/dev/null 2>&1; "$WIT" once >/dev/null 2>&1
m="$(q "select enforce_since is not null from wimse_workloads286 where witness='w-e2e.anexomail.com'")"; [ "$m" = t ] && say PASS "C1 the witness moved to WIMSE after its steady proofs" moved || say FAIL "C1 the move" "$m"
c="$(call -H "x-witness-token: $TOK")"; [ "$c" = 401 ] && say PASS "C2 the old token after the move" "$c" || say FAIL "C2 the old token after the move" "$c"
t="$(q "select count(*) from org_witness_tokens225 where witness='w-e2e.anexomail.com' and retired_at is null")"; [ "$t" = 0 ] && say PASS "C3 the shared token is retired in the database" "live tokens: $t" || say FAIL "C3 token retired" "$t"
n="$("$WIT" once 2>&1 | grep -ci 'refused\|does not verify\|denied')"; [ "$n" = 0 ] && say PASS "C4 the witness keeps working by WIMSE" "refusals: $n" || say FAIL "C4 witness after the move" "$n"
python3 "$HERE/proxy.py" 3202 404 "$D/fake.log" & sleep 1
o="$(ORG_WITNESS_API=http://127.0.0.1:3202 "$WIT" once 2>&1 | tail -1)"; s="$(grep -ci 'x-witness-token' "$D/fake.log" 2>/dev/null)"; s="${s:-0}"
[ "$s" = 0 ] && echo "$o" | grep -q "no way back" && say PASS "D1 downgrade: a fake engine answers 404; the token is never sent" "token sent: $s" || say FAIL "D1 downgrade" "token sent: $s; $o"
python3 "$HERE/proxy.py" 3203 tamper "$D/tamper.log" & sleep 1
o="$(ORG_WITNESS_API=http://127.0.0.1:3203 "$WIT" once 2>&1 | tail -1)"; echo "$o" | grep -q "does not verify" && say PASS "D2 an answer changed on the way back is refused by the witness" "refused" || say FAIL "D2 changed answer" "$o"
q "set anexo.e286_install='on'; insert into org_witnesses224 (witness,kind,host,key_fp,ed_pub,pq_pub) values ('race.anexomail.com','own_server','race.anexomail.com',repeat('b',16),repeat('7',64),repeat('8',3904)); select public.wimse_witness_sync286();" >/dev/null
for i in $(seq 1 25); do for way in token wimse; do ( q "select public.wimse_prove286('wimse://anexomail.com/witness-race-anexomail-com','org.witness.feed','ok','$way',1)" >/dev/null 2>&1 & ); done; done; sleep 7
r="$(q "select (w.enforce_since is not null)::text || ' ' || (select count(*) from wimse_proofs286 p where p.workload=w.workload and p.by_way='token' and p.created_at > w.enforce_since) from wimse_workloads286 w where w.witness='race.anexomail.com'")"
[ "$r" = "true 0" ] && say PASS "E1 race on the move: 50 logins at once, no token line after the move" "$r" || say FAIL "E1 race on the move" "$r"
q "update org_witnesses224 set retired_at=clock_timestamp() where witness='w-e2e.anexomail.com'" >/dev/null; sleep 61
o="$("$WIT" once 2>&1 | tail -1)"; echo "$o" | grep -qi "refused\|denied" && say PASS "E2 a retired witness is refused" "refused" || say FAIL "E2 retired witness" "$o"
v="$(q "select (public.wimse_verify286()->>'ok') || ' ' || (public.org_ledger_verify225()->>'ok')")"; [ "$v" = "true true" ] && say PASS "F1 both records verify after every attack" "$v" || say FAIL "F1 records" "$v"
# the checkout road: the awam engine's own probe against the real checkout engine, then attacks on that engine
grep -q "checkout road proven (two signatures)" "$D/engine.log" && [ -s "$D/wal/wimse-last-proven" ] && say PASS "G1 the awam engine's two-signature call is accepted by the real checkout engine" proven || say FAIL "G1 checkout road" "$(grep -i 'checkout road' "$D/engine.log" | tail -1)"
pay() { env PCP_KEY_FILE="$D/pcp.key" PCP_BASE=http://127.0.0.1:34400 bash "$ROOT/server/rust/polar-payment/pcp-call.sh" POST /api/v1/checkout/intent '{"wimse_probe":true}' | tr '\n' ' '; }
o="$(pay)"; echo "$o" | grep -q 'wimse_.* 401' && say PASS "G2 a thief with the shared pcp key but no engine identity" "401" || say FAIL "G2 pcp key alone" "$o"
o="$(curl -s -m 8 -w ' %{http_code}' -XPOST localhost:34400/api/v1/checkout/intent -H 'x-forwarded-for: 203.0.113.9' -d '{}')"; echo "$o" | grep -q ' 40[13]' && say PASS "G3 the checkout door from the internet" "refused" || say FAIL "G3 checkout from outside" "$o"
echo "$(( $(date +%s) - 90000 ))" > "$D/wal/wimse-mesh-since"; o="$(pay)"; echo "$o" | grep -q 'wimse_old_form.* 401' && say PASS "G4 the older one-signature form one day after the new one" "401 wimse_old_form" || say FAIL "G4 old form" "$o"
h="$(curl -s -m 5 -o /dev/null -w '%{http_code}' localhost:3200/rpc/health)"; [ "$h" = 200 ] && say PASS "F2 the engine is alive after every attack" "$h" || say FAIL "F2 engine alive" "$h"
PASSES=$((PASSES + $(grep -c '^PASS ' "$D/hack.out")))
echo "ATTACK RUN: passes=$PASSES fails=$FAILS"
[ "$FAILS" = 0 ] && [ "$PASSES" -lt 41 ] && { echo "ATTACK RUN: only $PASSES of the expected tests ran: NO receipt is written"; exit 1; }
# the receipt the commit gate reads (WIMSE MESH LAW): which exact bytes survived which number of attacks
if [ "$(seal)" != "$SEAL_BEFORE" ]; then echo "ATTACK RUN: a mesh file changed during the run: NO receipt is written"; exit 1; fi
if [ "$FAILS" = 0 ]; then
  python3 - "$ROOT" "$PASSES" <<'PY'
import hashlib,json,os,sys
root=os.path.abspath(sys.argv[1])
files=["server/rust/wimse2_core.rs","server/rust/wimse2_http.rs","server/rust/wimse2_glue.rs","server/rust/orghead_glue.rs","server/rust/orghead_sig.rs",
       "server/org-witness/src/main.rs","docs/cursor-work/sql/E286_wimse_workload_mesh.sql",
       "server/rust/billx_glue.rs","server/rust/polar-payment/main.rs","server/rust/polar-payment/meshcheck.rs","server/rust/polar-payment/intentcheckout.rs"]
out={"attacks_passed":int(sys.argv[2]),"fails":0,"sha256":{f:hashlib.sha256(open(os.path.join(root,f),"rb").read()).hexdigest() for f in files}}
open(os.path.join(root,"docs/claude/state/WIMSE-ATTACK.json"),"w").write(json.dumps(out,indent=1)+"\n")
PY
fi
[ "$FAILS" = 0 ]
