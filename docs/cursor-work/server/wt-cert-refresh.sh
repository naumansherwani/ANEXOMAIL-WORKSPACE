#!/usr/bin/env bash
# ANEXOMAIL awam P5 AW-R52-B: WebTransport certificate refresh (his 11 Dec 2026 words: P5 starts only when P3 and P4 are green; the live feed must be on WebTransport).
# WHY: the Rust engine listens on UDP 3443 with a ONE-TIME COPY of Caddy's certificate for anexochat.anexomail.com (ANEXOCHAT_WT_CERT / ANEXOCHAT_WT_KEY in /opt/anexomail-rust/.env).
# Caddy renews its own certificate every ~60 days, the copy never followed it: on 11 Dec 2026 his PROOF webtransport line said "certificate: EXPIRED ... left: -28 days", so every
# browser handshake failed and the live feed stayed on the 30 second poll. This script keeps the copy fresh, by itself, for ever.
# WHAT IT DOES (idempotent, prints only dates, names and paths, never a key):
#   1. reads the two PATHS from /opt/anexomail-rust/.env (never the key text),
#   2. looks in Caddy's own storage for a certificate of the host; a candidate counts only if it is not expired, names the host, and its private key matches the certificate,
#   3. the candidate with the latest end date wins; the copy is replaced only if the copy is missing, expired, or ends earlier than the winner,
#   4. replacement is atomic: the old pair is backed up (.bak.<stamp>), key and certificate are written next to the target and renamed into place (key chmod 600),
#   5. only when something changed the Rust engine is restarted ONCE (pm2 restart anexomail-rust) and /rpc/health is checked; a failed check puts the old pair back,
#   6. installs a daily job /etc/cron.d/anexomail-wt-cert (04:41) that runs this same script from /usr/local/sbin, so the next renewal needs nobody.
# If Caddy holds no usable certificate for the host the script says so in plain words (the usual cause: Caddy has no site block for the host, so nobody renews it) and changes nothing.
# DRY=1 shows the decision and changes nothing. NOCRON=1 skips step 6. Paths can be overridden for tests: ENVF, CADDY_CERTS, WT_HOST, RUST, PM2_BIN, CRON_FILE, SBIN.
# Exit code is always 0 when called from the web install (the caller ignores it); it is 2 only for a hard fault so a hand run shows it.
HOST="${WT_HOST:-anexochat.anexomail.com}"
ENVF="${ENVF:-/opt/anexomail-rust/.env}"
CC="${CADDY_CERTS:-/var/lib/caddy/.local/share/caddy/certificates}"
# the two places the repo's other scripts look for Caddy's certificates (the second one only when CADDY_CERTS is not set by hand)
CCROOTS="$CC"; [ -z "${CADDY_CERTS:-}" ] && CCROOTS="$CC /root/.local/share/caddy/certificates"
RUSTURL="${RUST:-http://127.0.0.1:3200}"
PM2="${PM2_BIN:-pm2}"
CRON_FILE="${CRON_FILE:-/etc/cron.d/anexomail-wt-cert}"
SBIN="${SBIN:-/usr/local/sbin}"
say() { echo "   wt-cert: $*"; }
command -v openssl >/dev/null 2>&1 || { say "FAIL: openssl missing, nothing done"; exit 2; }

readpath() { grep -hs "^$1=" "$ENVF" | head -1 | cut -d= -f2- | tr -d "\"'"; }
CERT="${ANEXOCHAT_WT_CERT:-$(readpath ANEXOCHAT_WT_CERT)}"
KEY="${ANEXOCHAT_WT_KEY:-$(readpath ANEXOCHAT_WT_KEY)}"
if [ -z "$CERT" ] || [ -z "$KEY" ]; then say "no ANEXOCHAT_WT_CERT / ANEXOCHAT_WT_KEY path in $ENVF, nothing done (WebTransport is OFF by design until they are set)"; exit 0; fi

enddate_epoch() { local e; e="$(openssl x509 -in "$1" -noout -enddate 2>/dev/null | sed 's/^notAfter=//')"; [ -n "$e" ] && date -d "$e" +%s 2>/dev/null || echo 0; }
pubhash_cert() { openssl x509 -in "$1" -noout -pubkey 2>/dev/null | openssl pkey -pubin -outform DER 2>/dev/null | openssl dgst -sha256 2>/dev/null | awk '{print $NF}'; }
pubhash_key() { openssl pkey -in "$1" -pubout -outform DER 2>/dev/null | openssl dgst -sha256 2>/dev/null | awk '{print $NF}'; }
usable() { # $1 cert, $2 key: not expired, names the host, key matches
  [ -s "$1" ] && [ -s "$2" ] || return 1
  openssl x509 -in "$1" -noout -checkend 0 >/dev/null 2>&1 || return 1
  openssl x509 -in "$1" -noout -ext subjectAltName 2>/dev/null | grep -q "DNS:${HOST}" || return 1
  local a b; a="$(pubhash_cert "$1")"; b="$(pubhash_key "$2")"
  [ -n "$a" ] && [ "$a" = "$b" ]
}

now="$(date +%s)"
cur_end=0; cur_state="missing"
if [ -s "$CERT" ]; then
  cur_end="$(enddate_epoch "$CERT")"
  if usable "$CERT" "$KEY"; then cur_state="valid"; else cur_state="not usable (expired, wrong name or key mismatch)"; fi
fi
[ "$cur_end" -gt 0 ] && cur_days=$(( (cur_end - now) / 86400 )) || cur_days="n/a"
say "copy in use: $cur_state, days left: $cur_days ($CERT)"

best=""; best_key=""; best_end=0
if [ -n "$(for d in $CCROOTS; do [ -d "$d" ] && echo "$d"; done)" ]; then
  while IFS= read -r c; do
    k="${c%.crt}.key"
    usable "$c" "$k" || continue
    e="$(enddate_epoch "$c")"
    if [ "$e" -gt "$best_end" ]; then best="$c"; best_key="$k"; best_end="$e"; fi
  done < <(find $CCROOTS -type f -name "${HOST}.crt" 2>/dev/null)
fi
if [ -n "$best" ]; then say "Caddy's best certificate for $HOST ends in $(( (best_end - now) / 86400 )) days"; else say "Caddy holds NO usable certificate for $HOST under $CCROOTS"; fi

changed=0
if [ -n "$best" ] && { [ "$cur_state" != "valid" ] || [ "$best_end" -gt "$cur_end" ]; }; then
  if [ "${DRY:-0}" = 1 ]; then
    say "DRY RUN: would replace the copy with Caddy's newer certificate and restart anexomail-rust once"
  else
    stamp="$(date +%s)"; dir="$(dirname "$CERT")"; kdir="$(dirname "$KEY")"
    mkdir -p "$dir" "$kdir" 2>/dev/null
    [ -s "$CERT" ] && cp -p "$CERT" "$CERT.bak.$stamp"
    [ -s "$KEY" ] && cp -p "$KEY" "$KEY.bak.$stamp"
    ( umask 077; cp "$best_key" "$KEY.new.$stamp" ) && cp "$best" "$CERT.new.$stamp" \
      && chmod 600 "$KEY.new.$stamp" && chmod 644 "$CERT.new.$stamp" \
      && mv -f "$KEY.new.$stamp" "$KEY" && mv -f "$CERT.new.$stamp" "$CERT"
    if [ $? -eq 0 ] && usable "$CERT" "$KEY"; then
      changed=1; say "copy replaced (old pair kept as .bak.$stamp)"
      if command -v "$PM2" >/dev/null 2>&1; then
        "$PM2" restart anexomail-rust --update-env >/dev/null 2>&1 </dev/null; "$PM2" save >/dev/null 2>&1 </dev/null
        ok=0
        for _ in 1 2 3 4 5 6 7 8 9 10 11 12; do
          sleep 3
          [ "$(curl -s -o /dev/null -w '%{http_code}' --max-time 4 "$RUSTURL/rpc/health" 2>/dev/null)" = "200" ] && { ok=1; break; }
        done
        if [ "$ok" = 1 ]; then say "engine restarted once, /rpc/health 200"
        else
          say "FAIL: engine did not answer after the restart, putting the old pair back"
          [ -s "$CERT.bak.$stamp" ] && mv -f "$CERT.bak.$stamp" "$CERT"; [ -s "$KEY.bak.$stamp" ] && mv -f "$KEY.bak.$stamp" "$KEY"
          "$PM2" restart anexomail-rust --update-env >/dev/null 2>&1 </dev/null
        fi
      else
        say "pm2 not found: restart the engine by hand so it loads the new certificate"
      fi
    else
      say "FAIL: could not put the new pair in place; the old pair is untouched or restored"
      [ -s "$CERT.bak.$stamp" ] && [ ! -s "$CERT" ] && mv -f "$CERT.bak.$stamp" "$CERT"
      [ -s "$KEY.bak.$stamp" ] && [ ! -s "$KEY" ] && mv -f "$KEY.bak.$stamp" "$KEY"
    fi
  fi
elif [ -n "$best" ]; then
  say "already fresh: the copy is as new as Caddy's certificate, nothing to do"
else
  if [ "$cur_state" != "valid" ]; then
    say "NOT FIXED: the copy is $cur_state and Caddy has nothing usable to copy. Usual cause: Caddy has no site block for $HOST, so nobody issues or renews it."
    if [ -n "$(for d in $CCROOTS; do [ -d "$d" ] && echo "$d"; done)" ]; then
      say "certificate folders Caddy has (names only):"
      find $CCROOTS -mindepth 2 -maxdepth 2 -type d 2>/dev/null | sed 's#.*/##' | sort -u | head -20 | sed 's/^/        /'
    else
      say "Caddy certificate folder not found: $CCROOTS (another path? CADDY_CERTS=...)"
    fi
    say "send these lines to Claude; nothing was changed"
  fi
fi

# the daily job, so the next renewal needs nobody (installed once, kept up to date on every run)
if [ -z "${NOCRON:-}" ] && [ "${DRY:-0}" != 1 ]; then
  self="$0"
  if [ -r "$self" ] && [ -d "$SBIN" ] && [ -w "$SBIN" ]; then
    cp "$self" "$SBIN/anexomail-wt-cert-refresh.sh.new" 2>/dev/null && chmod 755 "$SBIN/anexomail-wt-cert-refresh.sh.new" && mv -f "$SBIN/anexomail-wt-cert-refresh.sh.new" "$SBIN/anexomail-wt-cert-refresh.sh"
  fi
  if [ -x "$SBIN/anexomail-wt-cert-refresh.sh" ] && [ -d "$(dirname "$CRON_FILE")" ] && [ -w "$(dirname "$CRON_FILE")" ]; then
    printf '%s\n%s\n' '# keeps the WebTransport certificate copy of the Rust engine fresh (Caddy renews it); restarts the engine only when the copy changed' \
      "41 4 * * * root NOCRON=1 $SBIN/anexomail-wt-cert-refresh.sh >>/var/log/anexomail-wt-cert.log 2>&1" >"$CRON_FILE.new" && chmod 644 "$CRON_FILE.new" && mv -f "$CRON_FILE.new" "$CRON_FILE"
    say "daily job in place: $CRON_FILE (04:41)"
  else
    say "daily job NOT installed (no write access to $SBIN or $(dirname "$CRON_FILE"))"
  fi
fi
exit 0
