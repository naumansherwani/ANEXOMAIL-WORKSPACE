#!/usr/bin/env bash
# ORG-S3 (12 Dec 2026): READ-ONLY look at the Org export doors (SQL E231 + the Rust procedures org.export.make / org.export.fetch).
# It writes nothing and prints no key, token or password. It answers ONE question: why did "Make the file" answer HTTP 500?
#   A) the database side: is E231 in, and what does the make door answer for the real Max test company, called inside a transaction that is ROLLED BACK;
#   B) the REST side: the SAME call the Rust engine makes (the 7 arguments, JSON null for the address), with the URL and key the RUNNING engine uses (read from its own process
#      environment, never from a shell file: a .env is not always shell syntax, which is what broke the first look), and the real PostgREST answer (code and message);
#   C) the engine: marker, the installed file, whether it carries the reason log of ORG-155, the two doors without a sign-in, and the engine log lines "orgx: door ... failed: <reason>".
# NOTHING can be written: the filter used matches no line (and an empty ledger answers even earlier), so the door returns before it touches the chain.
# Run: git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/org-export-look.sh) 2>&1 | tail -40
set -u
SYNC_ENV="${SYNC_ENV:-/etc/anexomail/sync.env}"
# the value of KEY in a file, without ever running the file (quotes and a trailing carriage return are dropped)
envval() { [ -r "$1" ] || return 0; grep -m1 -E "^(export[[:space:]]+)?$2=" "$1" 2>/dev/null | sed -E "s/^(export[[:space:]]+)?$2=//; s/\r$//; s/^[\"']//; s/[\"']$//"; }
echo "== ORG EXPORT LOOK (read only)"
WORKING_URL="${WORKING_URL:-$(envval "$SYNC_ENV" WORKING_URL)}"

# ---- the real Max test company and its owner (ids are shown cut, they are not secrets but need not be long)
ORG=""; ACT=""
Q() { psql "$WORKING_URL" -X -q -At -v ON_ERROR_STOP=1 "$@" 2>&1; }
if [ -n "$WORKING_URL" ] && command -v psql >/dev/null 2>&1; then
  echo "A) SQL: make door present: $(Q -c "select to_regprocedure('public.org_export_make231(uuid, uuid, text, text, jsonb, text, integer)') is not null")  | door answers a made-up id: $(Q -c "select public.org_export_fetch231('00000000-0000-0000-0000-000000000001'::uuid, '00000000-0000-0000-0000-000000000002'::uuid, '00000000-0000-0000-0000-000000000003'::uuid)" | head -c 70)"
  IDS="$(Q -c "select m.org_id::text || ' ' || m.user_id::text from public.org_members m join auth.users u on u.id = m.user_id where lower(u.email) = 'business.max.test@anexomail.com' and lower(m.role::text) in ('owner','admin') limit 1")"
  ORG="${IDS%% *}"; ACT="${IDS##* }"
  if [ -n "$ORG" ] && [ "$ORG" != "$IDS" ] && [ ${#ORG} -eq 36 ]; then
    echo "   the Max test company ${ORG:0:8}... owner ${ACT:0:8}...; ledger lines in it: $(Q -c "select count(*) from public.org_audit_chain where org_id = '$ORG'::uuid")"
    R="$(psql "$WORKING_URL" -X -q -At <<SQL 2>&1 | tr '\n' ' ' | cut -c1-230
begin;
select public.org_export_make231('$ORG'::uuid, '$ACT'::uuid, 'look', 'csv', '{"kinds":[],"result":"all","q":"zz-no-line-has-this-text-7f3a91"}'::jsonb, null, 120);
rollback;
SQL
)"
    echo "   SQL make door for that company (rolled back): $R"
    # every other Org door for the same company, each in its own transaction that is ROLLED BACK (made-up targets): a door that meets a live table shape it does not know shows its error here
    BAD=0; N=0
    while IFS='|' read -r NAME CALL; do
      [ -n "$NAME" ] || continue; N=$((N+1))
      A="$(psql "$WORKING_URL" -X -q -At 2>&1 <<SQL | tr '\n' ' ' | cut -c1-170
begin;
select $CALL;
rollback;
SQL
)"
      case "$A" in *ERROR*) BAD=$((BAD+1)); echo "   DOOR FAILS on this database, $NAME: $A" ;; esac
    done <<DOORS
revoke|public.org_member_revoke224('$ORG'::uuid, '$ACT'::uuid, 'look', gen_random_uuid(), null)
policy|public.org_policy_toggle224('$ORG'::uuid, '$ACT'::uuid, 'look', gen_random_uuid(), true, null)
session|public.org_session_kill224('$ORG'::uuid, '$ACT'::uuid, 'look', gen_random_uuid(), null)
grant|public.org_break_glass_grant224('$ORG'::uuid, '$ACT'::uuid, 'look', 'look script door test, rolled back at once', 15, null)
grant-end|public.org_break_glass_revoke224('$ORG'::uuid, '$ACT'::uuid, 'look', gen_random_uuid(), null)
scan|public.org_risk_scan224('$ORG'::uuid, '$ACT'::uuid, 'look')
who-was-who|public.org_members_as_of224('$ORG'::uuid, now())
evidence|public.org_evidence_pack224('$ORG'::uuid)
DOORS
    echo "   the other $N Org doors, each rolled back: $((N-BAD)) answer, $BAD fail"
  else echo "   (the Max test company was not found in org_members: $IDS)"; fi
else echo "A) (no database url or no psql: the SQL part is skipped)"; fi

# ---- the URL and key the running engine really uses
PID="$(command -v pm2 >/dev/null 2>&1 && pm2 pid anexomail-rust 2>/dev/null | head -1)"
URL=""; KEY=""
if [ -n "$PID" ] && [ "$PID" -gt 0 ] 2>/dev/null && [ -r "/proc/$PID/environ" ]; then
  URL="$(tr '\0' '\n' < "/proc/$PID/environ" | grep -m1 '^SUPABASE4_URL=' | cut -d= -f2-)"
  KEY="$(tr '\0' '\n' < "/proc/$PID/environ" | grep -m1 '^SUPABASE4_SERVICE_ROLE_KEY=' | cut -d= -f2-)"
fi
for E in /opt/anexomail-rust/.env /opt/anexomail/.env; do [ -n "$URL" ] && [ -n "$KEY" ] && break; URL="${URL:-$(envval "$E" SUPABASE4_URL)}"; KEY="${KEY:-$(envval "$E" SUPABASE4_SERVICE_ROLE_KEY)}"; done
VERDICT=""
if [ -n "$URL" ] && [ -n "$KEY" ] && [ -n "$ORG" ] && [ ${#ORG} -eq 36 ]; then
  BODY="{\"p_org\":\"$ORG\",\"p_actor\":\"$ACT\",\"p_actor_label\":\"look\",\"p_format\":\"csv\",\"p_filter\":{\"kinds\":[],\"result\":\"all\",\"q\":\"zz-no-line-has-this-text-7f3a91\"},\"p_ip\":null,\"p_ttl_minutes\":120}"
  CODE="$(curl -s -m 20 -o /tmp/.oel.$$ -w '%{http_code}' -X POST "${URL%/}/rest/v1/rpc/org_export_make231" -H "apikey: $KEY" -H "authorization: Bearer $KEY" -H 'content-type: application/json' -d "$BODY")"
  WHAT="$(python3 -c 'import sys,json
raw=open(sys.argv[1]).read()
try:
  d=json.loads(raw)
except Exception:
  print("not JSON: " + raw[:160].replace("\n"," ")); sys.exit()
if isinstance(d,dict) and "ok" in d:
  print("error " + str(d.get("error")) if d.get("ok") is False else "ok, the door made a file (unexpected for this look)")
elif isinstance(d,dict) and (d.get("code") or d.get("message")):
  print("PostgREST code " + str(d.get("code","")) + ": " + str(d.get("message",""))[:200])
else:
  print("answer: " + raw[:160].replace("\n"," "))' /tmp/.oel.$$ 2>/dev/null)"
  rm -f /tmp/.oel.$$
  echo "B) REST (the engine's own call, its own URL and key): HTTP $CODE -> $WHAT"
  case "$CODE:$WHAT" in
    200:*nothing_to_export*|200:*forbidden*) VERDICT="REST and SQL are FINE: the make door answers properly for the real company ($WHAT)." ;;
    200:*) VERDICT="REST works and the door answered: $WHAT" ;;
    *) VERDICT="THE CAUSE: the REST layer refuses the engine's call with HTTP $CODE: $WHAT" ;;
  esac
else echo "B) REST: skipped (the engine's URL/key or the company was not found)"; fi

# ---- B2) the engine END TO END: a session for the Max test account (the Supabase admin magic link, the way max-account.sh does it; the token is never printed), then the SAME doors the
#      screen calls, body shaped like the browser ({"input": ...}), with a filter no line can match (nothing can be written) and a made-up export id
RPC="${RPC:-http://127.0.0.1:3200}"
if [ -n "$URL" ] && [ -n "$KEY" ] && command -v python3 >/dev/null 2>&1; then
  EM=business.max.test@anexomail.com
  HASH="$(curl -s -m 20 -H "apikey: $KEY" -H "authorization: Bearer $KEY" -H 'content-type: application/json' -d "{\"type\":\"magiclink\",\"email\":\"$EM\"}" "${URL%/}/auth/v1/admin/generate_link" | python3 -c 'import json,sys
try: print(json.load(sys.stdin).get("hashed_token",""))
except Exception: print("")')"
  TOK=""
  [ -n "$HASH" ] && TOK="$(curl -s -m 20 -H "apikey: $KEY" -H 'content-type: application/json' -d "{\"type\":\"magiclink\",\"token_hash\":\"$HASH\"}" "${URL%/}/auth/v1/verify" | python3 -c 'import json,sys
try: print(json.load(sys.stdin).get("access_token",""))
except Exception: print("")')"
  if [ -n "$TOK" ]; then
    for CALL in 'org.export.make|{"input":{"format":"csv","filter":{"kinds":[],"result":"all","q":"zz-no-line-has-this-text-7f3a91"}}}' 'org.export.fetch|{"input":{"export_id":"00000000-0000-0000-0000-0000000000aa"}}'; do
      P="${CALL%%|*}"; J="${CALL#*|}"
      EC="$(curl -s -m 25 -o /tmp/.oel3.$$ -w '%{http_code}' -X POST "$RPC/rpc/$P" -H "authorization: Bearer $TOK" -H 'content-type: application/json' -d "$J")"
      echo "B2) engine end to end, $P as the Max test account: HTTP $EC $(head -c 140 /tmp/.oel3.$$ 2>/dev/null | tr '\n' ' ')"
      # only when REST and SQL were fine may the engine path be blamed; a REST refusal stays THE CAUSE (the first look said the opposite while REST answered 400)
      case "$P:$EC:$VERDICT" in org.export.make:500:REST\ and\ SQL\ are\ FINE*) VERDICT="THE CAUSE IS ON THE ENGINE PATH: org.export.make answers HTTP 500 for the real account while the database and REST are fine; the engine log line below says why." ;; esac
    done; rm -f /tmp/.oel3.$$
  else echo "B2) engine end to end: skipped (no session could be made for $EM)"; fi
fi
TOK=""; KEY_SEEN=""

# ---- the engine
W=/opt/anexomail-web; MK=/var/lib/anexomail/rust-installed.tree
EXP="$({ git -C "$W" rev-parse origin/main:server/rust 2>/dev/null; for rf in rust-engine-install.sh cargo_fast_profile.py cargo_migration_deps.py; do git -C "$W" rev-parse "origin/main:docs/cursor-work/server/$rf" 2>/dev/null; done; } | sha1sum | cut -d' ' -f1)"
HAVE="$(cat "$MK" 2>/dev/null)"
BIN=/opt/anexomail-rust/target/release/anexomail-rust
echo "C) engine marker: $( [ "$HAVE" = "$EXP" ] && echo "SAME as the repo" || echo "DIFFERENT from the repo (${HAVE:0:8} vs ${EXP:0:8}): run the WEB line" ) | file $(stat -c '%y' "$BIN" 2>/dev/null | cut -c1-16) | has the export door: $(grep -c 'org_export_make231' "$BIN" 2>/dev/null) | has the reason log (ORG-155): $(grep -c 'orgx: door ' "$BIN" 2>/dev/null)  [0 = not yet: run the WEB line]"
RPC="${RPC:-http://127.0.0.1:3200}"
for P in org.staffAccess org.export.make; do
  echo "   engine without a sign-in, $P: HTTP $(curl -s -m 8 -o /dev/null -w '%{http_code}' -X POST "$RPC/rpc/$P" -H 'content-type: application/json' -d '{}')"
done
echo "   engine log lines about the Org doors (newest last):"
{ [ -n "$PID" ] && command -v pm2 >/dev/null 2>&1 && pm2 logs anexomail-rust --nostream --lines 400 2>/dev/null; cat /root/.pm2/logs/anexomail-rust-error*.log 2>/dev/null | tail -n 400; } | grep -E 'orgx: door|panicked' | sort -u | tail -5 | cut -c1-260 | sed 's/^/      /'
[ -n "$VERDICT" ] && echo "VERDICT: $VERDICT"
echo "DONE: read only, nothing was changed"
