#!/usr/bin/env bash
# ANEXOMAIL — SQL ab SERVER se (Supabase editor mein paste ki zaroorat nahi). Founder hukm 20 Oct 2026 21:28.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/sql-run.sh)
#   (bina naam = AUTO: repo ki saari nayi E-series (E37+) jo ledger mein naam se nahi, tarteeb se, phir unke CHECK_E<n>. Ya naam do, bina .sql ke: ... sql-run.sh) E48_outgoing_attachments CHECK_E48)
#   E28/E36 is mein nahi: unhein password chahiye (`bizpro-login-fix.sh` alag). E2..E34 purani, pehle chal chuki hain — naam de kar hi chalengi.
# Kya karta hai:
#   - /etc/anexomail/sync.env ka WORKING_URL (wahi jo baqi check scripts use karte hain), psql ON_ERROR_STOP
#   - file origin/main se aati hai; sha256 ledger `/var/lib/anexomail/sql-applied.tsv` mein likhta hai — wahi file wahi sha dobara NAHI chalti (FORCE=1 se chalegi)
#   - CHECK_*.sql sirf padhti hain: har baar chalti hain, ledger mein nahi likhi jatin; ok=false aaye to exit 1
#   - fail => wahin ruk jata hai, baqi files nahi chalti. Password/URL kabhi print nahi hota.
set -uo pipefail
REPO="${REPO:-/opt/anexomail-web}"
ENV_FILE="${ENV_FILE:-/etc/anexomail/sync.env}"
LEDGER="${LEDGER:-/var/lib/anexomail/sql-applied.tsv}"
SRC_DIR="${SRC_DIR:-}"   # sirf test ke liye: git ki jagah folder se padho
[ -r "$ENV_FILE" ] || { echo "FAIL: $ENV_FILE nahi mila"; exit 2; }
. "$ENV_FILE" 2>/dev/null
[ -n "${WORKING_URL:-}" ] || { echo "FAIL: WORKING_URL khali hai ($ENV_FILE)"; exit 2; }
command -v psql >/dev/null || { echo "FAIL: psql nahi mila"; exit 2; }
mkdir -p "$(dirname "$LEDGER")" 2>/dev/null; touch "$LEDGER" 2>/dev/null || { echo "FAIL: $LEDGER likh nahi sakta"; exit 2; }
[ -n "$SRC_DIR" ] || git -C "$REPO" fetch -q origin main 2>/dev/null
APPLIED=""
T="$(mktemp)"; trap 'rm -f "$T"' EXIT
AUTO=0
if [ $# -eq 0 ]; then
  # AUTO (founder 22 Oct 2026): bina naam = repo ki SAB E-series (E37 se aage; E28/E36 seeds nahi) jo ledger mein nahi (ya fix hui), number ki tarteeb se.
  # Pehle chali hui (wahi sha, ya sirf khali pehli line ka farq) dobara nahi; file ka matlab badla (fix) to dobara chalti hai.
  # Phir jo is baar nayi chali unke CHECK_E<n> (agar hai).
  AUTO=1
  if [ -n "$SRC_DIR" ]; then LIST="$(ls "$SRC_DIR" 2>/dev/null)"; else LIST="$(git -C "$REPO" ls-tree --name-only origin/main docs/cursor-work/sql/ 2>/dev/null | sed 's#.*/##')"; fi
  set --
  for f in $(echo "$LIST" | sed -n 's/^\(E\([0-9][0-9]*\)_[A-Za-z0-9_]*\)\.sql$/\2 \1/p' | sort -n | awk '$1>=37 && $1!=28 && $1!=36 {print $2}'); do
    # pending = naam ledger mein nahi, YA file ka matlab badla (sha alag; sirf khali pehli line ka farq pending nahi) — fix ki hui SQL (Rule 8) bhi isi se chalti hai
    if [ -n "$SRC_DIR" ]; then cat "$SRC_DIR/$f.sql" >"$T" 2>/dev/null; else git -C "$REPO" show "origin/main:docs/cursor-work/sql/$f.sql" >"$T" 2>/dev/null; fi
    [ -s "$T" ] || continue
    h1="$(sha256sum "$T" | cut -c1-16)"; h2=""; [ -z "$(head -n1 "$T")" ] && h2="$(tail -n +2 "$T" | sha256sum | cut -c1-16)"
    grep -q "^$f	$h1	" "$LEDGER" && continue
    [ -n "$h2" ] && grep -q "^$f	$h2	" "$LEDGER" && continue
    set -- "$@" "$f"
  done
  [ $# -gt 0 ] || { echo "AUTO: koi nayi SQL nahi — sab kuch ledger mein pehle se chali hui hai."; exit 0; }
  echo "AUTO: nayi SQL tarteeb se: $*"
  NEWSQL="$*"
fi
rc=0
for n in "$@"; do
  n="${n%.sql}"
  case "$n" in *[!A-Za-z0-9_]*|"") echo "FAIL: ghalat naam '$n'"; exit 2 ;; esac
  if [ -n "$SRC_DIR" ]; then cat "$SRC_DIR/$n.sql" >"$T" 2>/dev/null; else git -C "$REPO" show "origin/main:docs/cursor-work/sql/$n.sql" >"$T" 2>/dev/null; fi
  # 3 Nov 2026: the ANEXOChat/awam SQL lives in anexochat/sql/ (e.g. phase61_file_limits_quota, CHECK_phase61): same runner, same ledger, same CHECK rules
  [ -s "$T" ] || { if [ -n "$SRC_DIR" ]; then cat "$SRC_DIR/../../../anexochat/sql/$n.sql" >"$T" 2>/dev/null; else git -C "$REPO" show "origin/main:anexochat/sql/$n.sql" >"$T" 2>/dev/null; fi; }
  [ -s "$T" ] || { echo "FAIL: $n.sql repo mein nahi mili"; exit 2; }
  sha="$(sha256sum "$T" | cut -c1-16)"
  case "$n" in
    CHECK_*)
      echo "== $n (sirf padhta hai)"
      out="$(psql "$WORKING_URL" -X -v ON_ERROR_STOP=1 -At -F ' | ' -f "$T" 2>&1)"; prc=$?
      echo "$out" | grep -v '^NOTICE' | sed 's/ | t$/ | OK/; s/ | f$/ | **FAIL**/'
      [ $prc -eq 0 ] || { echo "!! $n chal nahi saki"; rc=1; }
      echo "$out" | grep -Eq ' [|] f$| [|] FAIL$' && { echo "!! $n mein FAIL row hai"; rc=1; }
      ;;
    *)
      alt=""; [ -z "$(head -n1 "$T")" ] && alt="$(tail -n +2 "$T" | sha256sum | cut -c1-16)"   # pehli khali line Rule 42 ne jodi — purani sha bhi pehchano
      if [ "${FORCE:-0}" != 1 ] && { grep -q "^$n	$sha	" "$LEDGER" || { [ -n "$alt" ] && grep -q "^$n	$alt	" "$LEDGER"; }; }; then echo "== $n: pehle se chali hui (sha $sha) — skip (FORCE=1 se dobara)"; continue; fi
      # 30 Dec 2026 09:05 (his word: "MAINAY SERVER PE NAHI RUN KIYA KAHIN COMPLICATIONS NAHI AA JAYE"): a file that already finished in the Supabase
      # editor is not run a second time. The database itself says so: same file text (body mark) and every step done. Read only.
      if [ "${FORCE:-0}" != 1 ] && grep -q 'sql_install_steps' "$T"; then
        bm="$(sed -n "s/^  ax_body text := '\([0-9a-f]\{16\}\)';$/\1/p" "$T" | head -1)"; tt="$(sed -n 's/^  ax_total int := \([0-9]*\);$/\1/p' "$T" | head -1)"
        if [ -n "$bm" ] && [ -n "$tt" ] && [ "$(psql "$WORKING_URL" -X -At -c "select 1 from public.sql_install_steps where name = '${n%%_*}' and body = '$bm' and total = $tt and step >= total" 2>/dev/null)" = 1 ]; then
          printf '%s\t%s\t%s\n' "$n" "$sha" "$(date -u +%FT%TZ)" >>"$LEDGER"; echo "== $n: Supabase editor mein pehle se poori lagi hui hai ($tt of $tt); dobara nahi chali, ledger mein likh diya"; continue
        fi
      fi
      echo "== $n chal rahi hai (sha $sha)"
      # 30 Dec 2026 06:1x (his paste: one run "active, 25 minutes" and nothing on the screen): a resumable E-file runs in SHORT PARTS. Each part is
      # its own transaction, so finished steps stay, a cut connection loses one part only, and every part prints how far it is.
      budget="${SQL_PART_MS:-45000}"; last=""
      grep -q 'sql_install_steps' "$T" && RESUME=1 || RESUME=0
      runfile(){ if [ "$RESUME" = 1 ]; then psql "$WORKING_URL" -X -v ON_ERROR_STOP=1 -q -c "set anexo.sql_budget_ms = '$budget'" -f "$T" 2>&1; else psql "$WORKING_URL" -X -v ON_ERROR_STOP=1 -q -f "$T" 2>&1; fi; }
      out="$(runfile)"; prc=$?
      while :; do
        waited=0; T0=$SECONDS; NOCONN='connection to server .*failed|server closed the connection unexpectedly|SSL SYSCALL error|connection to the server was lost'
        for try in 2 3; do
          if [ $prc -ne 0 ] && echo "$out" | grep -qE 'tuple concurrently updated|deadlock detected|lock timeout'; then
            echo "   (catalog race or deadlock with a live session -- same file once more, try $try)"; sleep 3; out="$(runfile)"; prc=$?
          fi
        done
        # another run is still working, or the pooler refused or cut the connection: wait and run the same file again (idempotent),
        # at most 40 minutes; an SQL error is never taken for that
        while [ $prc -ne 0 ] && echo "$out" | grep -qE "an earlier SQL run is still|lock timeout|$NOCONN" && [ $waited -lt 2400 ]; do
          # 1 Jan 2027: E300 gave up after 2 seconds because another run held a table. A lock is waited for like an earlier run. Only a run a closed
          # screen left behind is ended (idle in a transaction for over 2 minutes with a table locked, the rule E290 already carries), and it is said
          if [ $waited -ge 100 ] && ! echo "$out" | grep -qE "$NOCONN"; then
            psql "$WORKING_URL" -X -At -c "select 'ended a run that a closed screen left behind: session ' || x.pid from (select a.pid from pg_stat_activity a where a.datname = current_database() and a.pid <> pg_backend_pid() and a.state like 'idle in transaction%' and now() - a.xact_start > interval '2 minutes' and exists (select 1 from pg_locks l where l.pid = a.pid and l.granted and l.locktype = 'relation' and l.mode = 'AccessExclusiveLock') offset 0) x where pg_terminate_backend(x.pid)" 2>/dev/null || true
          fi
          if echo "$out" | grep -q 'an earlier SQL run is still'; then why="another SQL run is still working ($(echo "$out" | grep -o 'session [0-9]*, [a-z ]*, [0-9]* minutes' | head -1))"; elif echo "$out" | grep -q 'lock timeout'; then why="somebody else holds a table, the editor or another window"; else why="the database connection dropped"; fi
          msg="   ($n waits: $why. Do nothing; it starts by itself. Waited ${waited}s)"
          if [ -z "${SAID:-}" ] || [ $((SECONDS - SAID)) -ge 60 ]; then SAID=$SECONDS; echo "$msg"; { echo "$msg" >/dev/tty; } 2>/dev/null || true; fi
          sleep 20; out="$(runfile)"; prc=$?; waited=$((SECONDS-T0))
        done
        [ $waited -gt 0 ] && [ $prc -eq 0 ] && echo "   ($n: ran after waiting ${waited}s)"
        [ $prc -eq 0 ] && echo "$out" | grep -q 'NOT FINISHED YET' || break
        at="$(echo "$out" | grep -o 'step [0-9]* of [0-9]*' | tail -1)"
        msg="   ($n: $at done, going on. $(date +%H:%M:%S))"
        echo "$msg"; { echo "$msg" >/dev/tty; } 2>/dev/null || true
        # a part that moved no step needs more time, not the same again
        if [ "$at" = "$last" ]; then budget=$((budget*2)); [ $budget -gt 1800000 ] && { out="$out
ERROR:  $n did not move past $at"; prc=1; break; }; fi
        last="$at"
        out="$(runfile)"; prc=$?
      done
      echo "$out" | grep -v '^NOTICE\|^psql:.*NOTICE' | tail -12
      if [ $prc -ne 0 ]; then
        # 28 Dec 2026: the real cause sat above the last 12 lines (a long CONTEXT) and was cut off; it is now repeated at the very end,
        # one line each: the ERROR, its DETAIL and HINT, and the function that refused (at RAISE)
        echo "== ASAL GHALTI (yeh lines Claude ko bhejein):"
        echo "$out" | grep -E '(ERROR|DETAIL|HINT):|at RAISE' | grep -v 'pg_temp_[0-9]*\.e[0-9]*_ok' | head -6 | cut -c1-400
        echo "!! $n FAIL (exit $prc) — yahin ruk gaya, baqi nahi chali. Upar ka output Claude ko bhejein."; exit 1
      fi
      printf '%s\t%s\t%s\n' "$n" "$sha" "$(date -u +%FT%TZ)" >>"$LEDGER"
      APPLIED="$APPLIED $n"
      echo "   OK — ledger mein likh diya"
      ;;
  esac
done
# RULE 43 safety-net (founder 22 Oct 2026): jab bhi koi SQL is baar chali, E65 sweep (RLS ON, search_path pin, definer grants) dobara chalti hai — purani SQL
# functions bina pin ke bana deti hain (22 Oct: E37..E52 dobara chali to CHECK_E65 functions par FAIL aaya). Ledger se nahi, hamesha; idempotent.
if [ $rc -eq 0 ] && [ -n "$APPLIED" ]; then
  case " $APPLIED " in *" E65_rls_and_advisor_sweep "*) ;; *)
    if [ -n "$SRC_DIR" ]; then cat "$SRC_DIR/E65_rls_and_advisor_sweep.sql" >"$T" 2>/dev/null; else git -C "$REPO" show "origin/main:docs/cursor-work/sql/E65_rls_and_advisor_sweep.sql" >"$T" 2>/dev/null; fi
    if [ -s "$T" ]; then
      echo "== E65 sweep (RLS + advisor) — is baar ki SQL ke baad dobara"
      out="$(psql "$WORKING_URL" -X -v ON_ERROR_STOP=1 -q -f "$T" 2>&1)"; prc=$?
      if [ $prc -ne 0 ] && echo "$out" | grep -q 'tuple concurrently updated'; then
        echo "   (catalog race in the sweep -- once more)"; sleep 3
        out="$(psql "$WORKING_URL" -X -v ON_ERROR_STOP=1 -q -f "$T" 2>&1)"; prc=$?
      fi
      echo "$out" | grep -v '^NOTICE\|^psql:.*NOTICE' | tail -6
      [ $prc -eq 0 ] || { echo "!! E65 sweep FAIL"; rc=1; }
      if [ -n "$SRC_DIR" ]; then cat "$SRC_DIR/CHECK_E65.sql" >"$T"; else git -C "$REPO" show "origin/main:docs/cursor-work/sql/CHECK_E65.sql" >"$T"; fi
      echo "== CHECK_E65 (sirf padhta hai)"
      out="$(psql "$WORKING_URL" -X -v ON_ERROR_STOP=1 -At -F ' | ' -f "$T" 2>&1)"
      echo "$out" | grep -v '^NOTICE' | sed 's/ | t$/ | OK/; s/ | f$/ | **FAIL**/'
      echo "$out" | grep -Eq ' [|] f$| [|] FAIL$' && { echo "!! CHECK_E65 mein FAIL row hai"; rc=1; }
    fi ;;
  esac
fi
if [ "$AUTO" = 1 ] && [ $rc -eq 0 ]; then
  for n in $NEWSQL; do
    num="${n%%_*}"
    if [ -n "$SRC_DIR" ]; then [ -s "$SRC_DIR/CHECK_$num.sql" ] && exec_check=1 || exec_check=0; else git -C "$REPO" cat-file -e "origin/main:docs/cursor-work/sql/CHECK_$num.sql" 2>/dev/null && exec_check=1 || exec_check=0; fi
    [ "$exec_check" = 1 ] || continue
    if [ -n "$SRC_DIR" ]; then cat "$SRC_DIR/CHECK_$num.sql" >"$T"; else git -C "$REPO" show "origin/main:docs/cursor-work/sql/CHECK_$num.sql" >"$T"; fi
    echo "== CHECK_$num (sirf padhta hai)"
    out="$(psql "$WORKING_URL" -X -v ON_ERROR_STOP=1 -At -F ' | ' -f "$T" 2>&1)"; prc=$?
    echo "$out" | grep -v '^NOTICE' | sed 's/ | t$/ | OK/; s/ | f$/ | **FAIL**/'
    [ $prc -eq 0 ] || { echo "!! CHECK_$num chal nahi saki"; rc=1; }
    echo "$out" | grep -Eq ' [|] f$| [|] FAIL$' && { echo "!! CHECK_$num mein FAIL row hai"; rc=1; }
  done
fi
[ $rc -eq 0 ] && echo "DONE: sab theek." || echo "DONE: lekin upar FAIL hai."
exit $rc
