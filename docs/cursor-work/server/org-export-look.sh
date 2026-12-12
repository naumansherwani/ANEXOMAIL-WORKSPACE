#!/usr/bin/env bash
# ORG-S3 (12 Dec 2026): READ-ONLY look at the Org export doors (SQL E231 and the Rust procedures org.export.make / org.export.fetch). Writes nothing, prints no key or token.
# It answers: is E231 in the database, what the REST layer answers, whether the installed Rust engine is the one the repo wants (the marker is worked out the same way pull.sh works it out), whether the engine file contains the export door, and what the engine answers for org.export.make against a known door.
# against the repo, and what the engine log says about org.export / org_failed. Run it by hand: git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/org-export-look.sh) 2>&1 | tail -30
set -u
SYNC_ENV="${SYNC_ENV:-/etc/anexomail/sync.env}"; RUST_ENV="${RUST_ENV:-/opt/anexomail-rust/.env}"
echo "== ORG EXPORT LOOK (read only)"
if [ -r "$SYNC_ENV" ]; then . "$SYNC_ENV"; fi
if [ -n "${WORKING_URL:-}" ] && command -v psql >/dev/null 2>&1; then
  Q(){ psql "$WORKING_URL" -X -At -v ON_ERROR_STOP=1 "$@" 2>&1; }
  echo "   SQL: org_export_make231 present: $(Q -c "select to_regprocedure('public.org_export_make231(uuid, uuid, text, text, jsonb, text, integer)') is not null")"
  echo "   SQL: the door answers a made-up id with: $(Q -c "select public.org_export_fetch231('00000000-0000-0000-0000-000000000001'::uuid, '00000000-0000-0000-0000-000000000002'::uuid, '00000000-0000-0000-0000-000000000003'::uuid)::text")"
  echo "   SQL: signature seen by the REST layer: $(Q -c "select pg_get_function_arguments('public.org_export_make231(uuid, uuid, text, text, jsonb, text, integer)'::regprocedure)")"
else echo "   (no database url or no psql: SQL part skipped)"; fi
for E in "$RUST_ENV" /opt/anexomail/.env; do
  [ -r "$E" ] || continue
  set -a; . "$E"; set +a
  if [ -n "${SUPABASE4_URL:-}" ] && [ -n "${SUPABASE4_SERVICE_ROLE_KEY:-}" ]; then
    R="$(curl -s -m 15 -o /tmp/.oel.$$ -w '%{http_code}' -X POST "${SUPABASE4_URL%/}/rest/v1/rpc/org_export_fetch231" -H "apikey: $SUPABASE4_SERVICE_ROLE_KEY" -H "authorization: Bearer $SUPABASE4_SERVICE_ROLE_KEY" -H 'content-type: application/json' -d '{"p_org":"00000000-0000-0000-0000-000000000001","p_actor":"00000000-0000-0000-0000-000000000002","p_id":"00000000-0000-0000-0000-000000000003"}')"
    echo "   REST ($E): org_export_fetch231 called like the Rust engine: HTTP $R, answer: $(head -c 200 /tmp/.oel.$$ 2>/dev/null)"
    rm -f /tmp/.oel.$$; break
  fi
done
# the marker pull.sh keeps is a sha1 over the Rust tree AND the installer and its two helpers, so it is worked out the same way here before it is compared
W=/opt/anexomail-web; MK=/var/lib/anexomail/rust-installed.tree
EXP="$({ git -C "$W" rev-parse origin/main:server/rust 2>/dev/null; for rf in rust-engine-install.sh cargo_fast_profile.py cargo_migration_deps.py; do git -C "$W" rev-parse "origin/main:docs/cursor-work/server/$rf" 2>/dev/null; done; } | sha1sum | cut -c1-40)"
HAVE="$(cat $MK 2>/dev/null)"
echo "   Rust marker here: ${HAVE:0:12}; what the repo wants now: ${EXP:0:12}: $( [ "$HAVE" = "$EXP" ] && echo SAME, the new engine is installed || echo DIFFERENT, the new engine is NOT installed )"
BIN=/opt/anexomail-rust/target/release/anexomail-rust
if [ -r "$BIN" ]; then
  echo "   engine file: $(stat -c '%y' "$BIN" | cut -c1-16); knows the export door (the text org_export_make231 is inside): $(grep -c 'org_export_make231' "$BIN")  [0 = old engine, 1 or more = new engine]"
else echo "   engine file not found at $BIN"; fi
RPC="${RPC:-http://127.0.0.1:3200}"
for P in org.staffAccess org.export.make; do
  echo "   engine answer without a sign-in for $P: HTTP $(curl -s -m 8 -o /tmp/.oel2.$$ -w '%{http_code}' -X POST "$RPC/rpc/$P" -H 'content-type: application/json' -d '{}') $(head -c 120 /tmp/.oel2.$$ 2>/dev/null | tr '\n' ' ')"
done; rm -f /tmp/.oel2.$$
echo "   (a door the engine owns answers 401 without a sign-in; if org.export.make answers 404 or 500 while org.staffAccess answers 401, the engine does not know it yet)"
echo "   Rust step of the last web install, from the pm2 and install logs:"
{ command -v pm2 >/dev/null 2>&1 && pm2 logs anexomail-rust --nostream --lines 200 2>/dev/null; } | grep -iE 'org\.export|org_export|procedure_not_in_rust|error\[|panicked' | tail -6 | cut -c1-220 | sed 's/^/      /'
echo "DONE: read only, nothing was changed"
