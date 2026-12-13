#!/usr/bin/env bash
# ORG-S2 (11 Dec 2026): READ-ONLY look at the signed heads of the company audit logs (no write, no key, no token printed). pull.sh runs it after the witness step; you can run it by hand any time.
# It answers in plain words: is the head signer alive (a key registered, the engine log), how many companies have chain lines and signed heads, who is behind, how many witnesses, the quorum policy,
# split views (must be 0), and whether the governance ledger (SHA-256 AND SHA-512 chains) verifies. No fake data is ever created: a company with no admin action has no chain line and needs no head.
set -u
SYNC_ENV="${SYNC_ENV:-/etc/anexomail/sync.env}"
[ -r "$SYNC_ENV" ] || { echo "   (org heads: $SYNC_ENV is not readable, skipped)"; exit 0; }
# shellcheck disable=SC1090
. "$SYNC_ENV"; [ -n "${WORKING_URL:-}" ] || { echo "   (org heads: no database url, skipped)"; exit 0; }
command -v psql >/dev/null 2>&1 || { echo "   (org heads: psql missing, skipped)"; exit 0; }
Q(){ psql "$WORKING_URL" -X -At -v ON_ERROR_STOP=1 "$@" 2>/dev/null; }
[ "$(Q -c "select to_regprocedure('public.org_signer_health225()') is not null")" = "t" ] || { echo "   PROOF org heads: SQL E225 is not installed yet (run the SQL line)"; exit 0; }
H="$(Q -c "select public.org_signer_health225()::text")"
P(){ printf '%s' "$H" | python3 -c "import json,sys; d=json.load(sys.stdin); print(d$1)" 2>/dev/null; }
CH="$(Q -c "select count(distinct org_id) from public.org_audit_chain where org_id is not null")"; HD="$(Q -c "select count(distinct org_id) from public.org_chain_heads224")"
CS="$(Q -c "select count(*) from public.org_chain_cosigs224 where signed_at is not null")"
echo "   companies with chain lines: ${CH:-?}, with a signed head: ${HD:-?}, witness cosignatures: ${CS:-?}"
echo "   head keys active: $(P "['active_keys']"), witnesses active: $(P "['active_witnesses']"), companies waiting for a head: $(P "['orgs_lagging']"), split views: $(P "['split_views']")"
echo "   quorum policy: $(Q -c "select 'at least '||min_total||' witness(es)'||case when array_length(require_kinds,1) > 0 then ', including '||array_to_string(require_kinds, ' and ') else '' end from public.org_quorum_policy225 order by seq desc limit 1")"
LV="$(P "['ledger']['ok']")"; [ "$LV" = "True" ] && echo "   governance ledger (SHA-256 and SHA-512 chains): verifies, $(P "['ledger']['lines']") lines" || echo "   governance ledger: DOES NOT VERIFY ($(P "['ledger']['problem']")): send this to Claude"
# The engine runs under pm2 (not a systemd unit), so its own lines are read from pm2 first; the journal of a systemd unit is only the second place (11 Dec 2026, his paste showed "no orghead line").
ENG="$( { command -v pm2 >/dev/null 2>&1 && pm2 logs anexomail-rust --nostream --lines 3000 2>/dev/null; journalctl -u anexomail-rust --since '-2days' --no-pager 2>/dev/null; } | grep -E 'orghead: (head signer ON|head signing is OFF|the key folder|ALARM|round failed)' | tail -2 | sed 's/^.*orghead: /orghead: /' | cut -c1-160)"
KID="$(Q -c "select kid from public.org_head_keys225 where retired_at is null order by created_at desc limit 1")"
[ -n "$KID" ] && echo "   active head signer key id: $KID (the database holds only the public key, the seeds never leave /var/lib/anexomail/org-head-keys)"
if [ -n "$ENG" ]; then printf '   engine says: %s\n' "$ENG"
elif [ -n "$KID" ]; then echo "   engine log: no orghead line in the pm2 log window (the signer registered its key, so it did start; the line scrolls out of the log)"
else echo "   engine log: no orghead line and no active key: the head signer is NOT running (pm2 logs anexomail-rust --lines 80 | grep orghead)"; fi
for I in a b; do
  W="/var/lib/anexomail-org-witness-$I"; SV="anexomail-org-witness-$I"; [ -d "$W" ] || continue
  echo "   witness $I: service $(systemctl is-active "$SV" 2>/dev/null || echo not-found), journal lines: $( [ -r "$W/journal.jsonl" ] && wc -l < "$W/journal.jsonl" || echo unreadable )"
done
# Storage Box copy of witness b (11 Dec 2026): proves the copy really arrives, with the SAME pinned host key and job-only key the witness uses; read only (ls), never prints a key.
BENV="/etc/anexomail/org-witness-b.env"
if [ -r "$BENV" ]; then
  BM="$(grep -m1 '^ORG_WITNESS_MIRROR=' "$BENV" | cut -d= -f2-)"; BK="$(grep -m1 '^ORG_WITNESS_MIRROR_KEY=' "$BENV" | cut -d= -f2-)"; BS="$(grep -m1 '^ORG_WITNESS_STATE=' "$BENV" | cut -d= -f2-)"
  if [ -n "$BM" ] && [ -r "$BK" ] && [ -s "$BS/known_hosts" ]; then
    BU="${BM%%:*}"; BD="${BM#*:}"
    BN="$(ssh -p 23 -o BatchMode=yes -o ConnectTimeout=15 -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$BS/known_hosts" -o GlobalKnownHostsFile=/dev/null -o IdentitiesOnly=yes -i "$BK" "$BU" ls "$BD" 2>/dev/null | wc -l)"
    if [ "${BN:-0}" -gt 0 ]; then echo "   Storage Box copy of witness b: $BN file(s) are on the box (the copy arrives)"; else echo "   Storage Box copy of witness b: NO file on the box yet (it copies after a poll, about 30 seconds; if it stays empty send this line to Claude)"; fi
    echo "   Storage Box host key pinned (compare with the Hetzner Console once):"; ssh-keygen -lf "$BS/known_hosts" 2>/dev/null | sed 's/^/      /'
    MF=0; [ -r "$BS/journal.jsonl" ] && MF="$(grep -c mirror_failed "$BS/journal.jsonl" 2>/dev/null | head -1)"; case "${MF:-0}" in ''|*[!0-9]*) MF=0;; esac; if [ "$MF" -gt 0 ]; then
      LF="$(grep mirror_failed "$BS/journal.jsonl" 2>/dev/null | tail -1 | grep -o '"at":[0-9]*' | head -1 | cut -d: -f2)"; case "$LF" in ''|*[!0-9]*) LF=0;; esac
      if [ "$LF" -gt 0 ]; then LA=$(( ( $(date +%s) - LF ) / 60 )); echo "   !! witness b journal records $MF failed copy(ies) to the box; the LAST one was $LA minute(s) ago (a failure is journaled at most once in 10 minutes, so one old line with files on the box means it worked afterwards)"; else echo "   !! witness b journal records $MF failed copy(ies) to the box (time of the last one not readable)"; fi
    fi
  else echo "   Storage Box copy of witness b: settings or key or pinned host key missing (run the box script, then the WEB line)"; fi
fi
SP="$(Q -c "select count(*) from public.org_split_view225")"
if [ "${SP:-0}" != "0" ]; then echo "   !! split views recorded: $SP (a witness saw another root than the published head): send this to Claude"; fi
if [ "${HD:-0}" = "0" ]; then echo "   PROOF org heads: the signer and the witnesses are installed; no company has an admin action yet, so there is nothing to sign (nothing is faked to show otherwise)"
else echo "   PROOF org heads: $HD company(ies) have signed heads, witnessed by $CS cosignature(s)"; fi
exit 0
