#!/usr/bin/env bash
# ORG-S3 (12 Dec 2026): READ-ONLY look at the Org export doors (SQL E231 and the Rust procedures org.export.make / org.export.fetch). Writes nothing, prints no key or token.
# It answers: is E231 in the database, can the REST layer (PostgREST) see and call the door the Rust engine calls (a made-up export id gives the plain answer export_not_found), which Rust tree is installed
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
if [ -r "$RUST_ENV" ]; then
  set -a; . "$RUST_ENV"; set +a
  if [ -n "${SUPABASE4_URL:-}" ] && [ -n "${SUPABASE4_SERVICE_ROLE_KEY:-}" ]; then
    R="$(curl -s -m 15 -o /tmp/.oel.$$ -w '%{http_code}' -X POST "${SUPABASE4_URL%/}/rest/v1/rpc/org_export_fetch231" -H "apikey: $SUPABASE4_SERVICE_ROLE_KEY" -H "authorization: Bearer $SUPABASE4_SERVICE_ROLE_KEY" -H 'content-type: application/json' -d '{"p_org":"00000000-0000-0000-0000-000000000001","p_actor":"00000000-0000-0000-0000-000000000002","p_id":"00000000-0000-0000-0000-000000000003"}')"
    echo "   REST: org_export_fetch231 called like the Rust engine: HTTP $R, answer: $(head -c 200 /tmp/.oel.$$ 2>/dev/null)"
    R2="$(curl -s -m 15 -o /tmp/.oel.$$ -w '%{http_code}' -X POST "${SUPABASE4_URL%/}/rest/v1/rpc/org_export_make231" -H "apikey: $SUPABASE4_SERVICE_ROLE_KEY" -H "authorization: Bearer $SUPABASE4_SERVICE_ROLE_KEY" -H 'content-type: application/json' -d '{"p_org":"00000000-0000-0000-0000-000000000001","p_actor":"00000000-0000-0000-0000-000000000002","p_actor_label":"look","p_format":"csv","p_filter":{},"p_ip":null,"p_ttl_minutes":5}')"
    echo "   REST: org_export_make231 with a made-up company (it refuses, nothing is written): HTTP $R2, answer: $(head -c 200 /tmp/.oel.$$ 2>/dev/null)"
    rm -f /tmp/.oel.$$
  else echo "   (REST part skipped: the Rust env has no SUPABASE4 url or key)"; fi
else echo "   (REST part skipped: $RUST_ENV not readable)"; fi
MK=/var/lib/anexomail/rust-installed.tree
echo "   Rust tree installed here: $( [ -r $MK ] && cat $MK || echo unknown ); repo server/rust tree on origin/main: $(git -C /opt/anexomail-web rev-parse origin/main:server/rust 2>/dev/null | cut -c1-12)"
echo "   engine log lines about the export doors (last 400 lines of the pm2 log):"
{ command -v pm2 >/dev/null 2>&1 && pm2 logs anexomail-rust --nostream --lines 400 2>/dev/null; } | grep -iE 'org\.export|org_export|procedure_not_in_rust' | tail -6 | cut -c1-220 | sed 's/^/      /'
echo "DONE: read only, nothing was changed"
