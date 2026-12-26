#!/usr/bin/env bash
# ORG-S2 (phase BL-AWAM-ORG, 11 Dec 2026, his words: S2 shuru kero, the witness programs on his own server and Storage Box; no mock data, no fake rows): installs and UPDATES the witness program (server/org-witness).
# The witness is an independent program with its OWN keys, token and state folder; it cosigns the signed chain heads of company audit logs only after checking them (docs in server/org-witness/src/main.rs).
# What this script does (idempotent, safe to run again, it writes NO data into any company, only the registry of witnesses of its own):
#   1. copies server/org-witness and the four shared Rust files from origin/main, runs cargo test (a failure installs nothing), builds, keeps the old binary as .bak, installs the new one atomically;
#   2. instance "a" (kind own_server, this server): own system user, own folder /var/lib/anexomail-org-witness-a (mode 700), env file /etc/anexomail/org-witness-a.env (made only if missing), systemd unit with
#      hardening, `init` (keys and token are made once, mode 600, never printed), REGISTRATION in the database through the E224/E225 doors with PUBLIC values only (the two public keys, the fingerprint, the SHA-512 of the token);
#   3. instance "b" (kind storage_box) ONLY when /etc/anexomail/org-witness-b.env exists (he makes it once with his Storage Box host, user and ssh key path): the same program, its own user, keys and folder; a Hetzner
#      Storage Box cannot run programs (SSH on port 23 only gives rsync, sftp, scp, borg), so this instance runs here and its journal and last heads are COPIED to the Storage Box after every poll (ORG_WITNESS_MIRROR);
#   4. starts / restarts the services ONLY when the binary or the unit changed, and prints a proof: service active, journal verifies, registered, key fingerprint.
# Honest independence: instance a is a separate process with separate keys and a separate folder, but one administrator (root) can read all of it. The Storage Box copy and a witness on a second machine are what
# make a lie visible to someone else. Needs SQL E225 first (the script says so and installs nothing if it is missing). Exit 0 = ok or nothing to do, non-zero = failed (nothing half-installed is left running).
# pull.sh runs it from origin/main only when the witness sources or this script changed (marker /var/lib/anexomail/org-witness-installed.tree); SKIP_ORG_WITNESS=1 skips it there.
set -u
REPO="${REPO:-/opt/anexomail-web}"; ROOT="${ORG_WITNESS_ROOT:-/opt/anexomail-org-witness}"; BIN="$ROOT/anexo-org-witness"; SYNC_ENV="${SYNC_ENV:-/etc/anexomail/sync.env}"; ETC="${ORG_WITNESS_ETC:-/etc/anexomail}"; UNITDIR="${ORG_WITNESS_UNITDIR:-/etc/systemd/system}"; VARLIB="${ORG_WITNESS_VARLIB:-/var/lib}"
command -v psql >/dev/null 2>&1 || { echo "FAIL: psql nahi"; exit 2; }
[ -r "$SYNC_ENV" ] || { echo "FAIL: $SYNC_ENV nahi"; exit 2; }
# shellcheck disable=SC1090
. "$SYNC_ENV"
[ -n "${WORKING_URL:-}" ] || { echo "FAIL: WORKING_URL khali"; exit 2; }
Q(){ psql "$WORKING_URL" -X -At -v ON_ERROR_STOP=1 "$@"; }
[ "$(Q -c "select to_regprocedure('public.org_witness_token_issue225(text, text)') is not null" 2>/dev/null)" = "t" ] || { echo "SKIP: SQL E225 is not installed yet: run the SQL line first, then this line again (nothing was installed)"; exit 0; }
command -v cargo >/dev/null 2>&1 || export PATH="$HOME/.cargo/bin:$PATH"
command -v cargo >/dev/null 2>&1 || { echo "FAIL: cargo nahi mila"; exit 2; }
git -C "$REPO" cat-file -e origin/main:server/org-witness/Cargo.toml 2>/dev/null || { echo "FAIL: server/org-witness is not on origin/main"; exit 2; }
# The shared Rust files are read from the #[path] lines of the witness main.rs itself (26 Dec 2026 root fix: vaultwit_core.rs was added to the program but not
# to a fixed list here, so the tests could not compile on the server and nothing was installed). A fixed list can never drift from the code again.
SHARED="$(git -C "$REPO" show origin/main:server/org-witness/src/main.rs 2>/dev/null | grep -oE '#\[path = "\.\./\.\./rust/[a-z0-9_]+\.rs"\]' | sed -E 's#.*/rust/([a-z0-9_]+\.rs).*#\1#' | sort -u | tr '\n' ' ')"
[ -n "$SHARED" ] || SHARED="merkle_core.rs orghead_core.rs orghead_journal.rs orghead_sig.rs"
echo "   shared files from the program itself: $SHARED"
B="$ROOT/build"; mkdir -p "$B/server/org-witness/src" "$B/server/rust"
echo "== org witness 1/3: tests + build (nothing running is touched yet)"
for f in Cargo.toml Cargo.lock $(git -C "$REPO" ls-tree -r --name-only origin/main server/org-witness/src | grep -E '\.rs$' | sed 's#^server/org-witness/##'); do
  git -C "$REPO" show "origin/main:server/org-witness/$f" >"$B/server/org-witness/$f.new" 2>/dev/null && [ -s "$B/server/org-witness/$f.new" ] || { echo "FAIL: $f"; exit 2; }
done
for f in $SHARED; do git -C "$REPO" show "origin/main:server/rust/$f" >"$B/server/rust/$f.new" 2>/dev/null && [ -s "$B/server/rust/$f.new" ] || { echo "FAIL: server/rust/$f"; exit 2; }; done
for f in $(cd "$B/server/org-witness" && ls *.new src/*.new 2>/dev/null); do mv -f "$B/server/org-witness/$f" "$B/server/org-witness/${f%.new}"; done
for f in $SHARED; do mv -f "$B/server/rust/$f.new" "$B/server/rust/$f"; done
(cd "$B/server/org-witness" && cargo test --release 2>&1 | grep -E "test result|FAILED|^error" | head -4)
(cd "$B/server/org-witness" && cargo test --release >/dev/null 2>&1) || { echo "FAIL: tests (nothing installed, nothing running was touched)"; exit 3; }
(cd "$B/server/org-witness" && nice cargo build --release 2>&1 | tail -1); NEW="$B/server/org-witness/target/release/anexomail-org-witness"; [ -x "$NEW" ] || { echo "FAIL: build (nothing installed)"; exit 3; }
CHANGED=0
if [ -x "$BIN" ] && cmp -s "$NEW" "$BIN"; then echo "   the installed binary already equals this build"; else
  [ -x "$BIN" ] && cp -p "$BIN" "$BIN.bak.$(date +%s)"
  install -m 0755 "$NEW" "$BIN.new" && mv -f "$BIN.new" "$BIN"; CHANGED=1; echo "   binary installed (old one kept as .bak)"
fi
INSTANCES="a"; [ -r "$ETC/org-witness-b.env" ] && INSTANCES="a b"
RC=0
for I in $INSTANCES; do
  echo "== org witness 2/3: instance $I"
  ENVF="$ETC/org-witness-$I.env"; USR="orgwitness-$I"; STATE="$VARLIB/anexomail-org-witness-$I"; SVC="anexomail-org-witness-$I"
  if [ ! -e "$ENVF" ]; then
    [ "$I" = a ] || { echo "FAIL: $ENVF is missing"; RC=4; continue; }
    umask 077; cat >"$ENVF" <<ENV
# org witness, instance a (own server). Made by org-witness-install.sh; change it only with a person's care, then: systemctl restart $SVC
ORG_WITNESS_NAME=org-witness-a.anexomail.com
ORG_WITNESS_KIND=own_server
ORG_WITNESS_HOST=anexochat.anexomail.com
ORG_WITNESS_API=http://127.0.0.1:3200
ORG_WITNESS_STATE=$STATE
ORG_WITNESS_POLL_S=30
ENV
    umask 022; echo "   made $ENVF"
  fi
  id "$USR" >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin "$USR"
  mkdir -p "$STATE"; chown "$USR:$USR" "$STATE"; chmod 700 "$STATE"
  # the Storage Box key (instance b) must be readable by the instance user only
  KEYF="$(grep -m1 '^ORG_WITNESS_MIRROR_KEY=' "$ENVF" | cut -d= -f2-)"; if [ -n "$KEYF" ] && [ -r "$KEYF" ]; then chown "$USR:$USR" "$KEYF" 2>/dev/null; chmod 600 "$KEYF" 2>/dev/null; fi
  # the Storage Box identity (11 Dec 2026): the witness checks the box against ITS OWN known_hosts file in its state folder (StrictHostKeyChecking=yes, nothing is trusted on the fly).
  # Made ONCE here from a scan of the box host key; the fingerprints are printed so the owner can compare them by eye with the Hetzner Console before trusting the box.
  MIR="$(grep -m1 '^ORG_WITNESS_MIRROR=' "$ENVF" | cut -d= -f2-)"
  if [ -n "$MIR" ] && [ ! -s "$STATE/known_hosts" ]; then
    MH="${MIR#*@}"; MH="${MH%%:*}"; MPT="$(grep -m1 '^ORG_WITNESS_MIRROR_PORT=' "$ENVF" | cut -d= -f2-)"; case "$MPT" in ''|*[!0-9]*) MPT=23;; esac
    if printf '%s' "$MH" | grep -Eq '^[a-z0-9.-]+$' && ssh-keyscan -p "$MPT" -t ed25519,ecdsa,rsa "$MH" > "$STATE/known_hosts.new" 2>/dev/null && [ -s "$STATE/known_hosts.new" ]; then
      mv "$STATE/known_hosts.new" "$STATE/known_hosts"; chown "$USR:$USR" "$STATE/known_hosts"; chmod 600 "$STATE/known_hosts"
      echo "   Storage Box host key pinned for $MH (compare with the Hetzner Console before you trust it):"; ssh-keygen -lf "$STATE/known_hosts" 2>/dev/null | sed 's/^/      /'
    else rm -f "$STATE/known_hosts.new"; echo "   WARN: could not read the host key of the Storage Box ($MH port $MPT): the copy will fail until SSH answers there (Hetzner Console: SSH support ON)"; fi
  fi
  RUNAS(){ runuser -u "$USR" -- env $(grep -E '^ORG_WITNESS_[A-Z_]+=' "$ENVF" | xargs) "$@"; }
  REG="$(RUNAS "$BIN" init 2>&1)" || { echo "FAIL: init: $(printf '%s' "$REG" | head -c 200)"; RC=4; continue; }
  printf '%s' "$REG" | python3 -c 'import json,sys; json.load(sys.stdin)' 2>/dev/null || { echo "FAIL: init did not print the registration"; RC=4; continue; }
  # registration: public values only, through psql variables (never pasted into the SQL text), the shapes are re-checked here
  eval "$(printf '%s' "$REG" | python3 -c '
import json,re,sys
r=json.load(sys.stdin)
ok=re.fullmatch(r"[a-z0-9][a-z0-9._:-]{2,79}",r["witness"]) and r["kind"] in ("own_server","storage_box") and re.fullmatch(r"[a-z0-9.-]+",r["host"]) and re.fullmatch(r"[0-9a-f]{32}",r["key_fp"]) and re.fullmatch(r"[0-9a-f]{64}",r["ed_pub"]) and re.fullmatch(r"[0-9a-f]{3904}",r["pq_pub"]) and re.fullmatch(r"[0-9a-f]{128}",r["token_sha512"])
if not ok: print("W="); sys.exit(0)
for k,v in (("W",r["witness"]),("K",r["kind"]),("H",r["host"]),("FP",r["key_fp"]),("ED",r["ed_pub"]),("PQ",r["pq_pub"]),("TH",r["token_sha512"])): print("%s=%s"%(k,v))
')" 2>/dev/null
  [ -n "${W:-}" ] || { echo "FAIL: the registration values did not pass the shape check"; RC=4; continue; }
  RES="$(printf '%s\n' "select public.org_witness_register224(:'w', :'k', :'h', :'fp', :'ed', :'pq');" | Q -v w="$W" -v k="$K" -v h="$H" -v fp="$FP" -v ed="$ED" -v pq="$PQ" -f - 2>&1)"
  case "$RES" in *'"ok": true'*) echo "   registered in the database: $W ($K, $H)";;
    *witness_exists*) EX="$(printf '%s\n' "select public.org_witness_keys225(:'w') ->> 'key_fp';" | Q -v w="$W" -f - 2>/dev/null)"
      if [ "$EX" = "$FP" ]; then echo "   already registered with this key: $W"; else echo "FAIL: $W is registered with ANOTHER key (the state folder was replaced). A registry entry is never overwritten: use a new ORG_WITNESS_NAME in $ENVF"; RC=4; continue; fi;;
    *) echo "FAIL: registration refused: $(printf '%s' "$RES" | tr '\n' ' ' | head -c 220)"; RC=4; continue;; esac
  TR="$(printf '%s\n' "select public.org_witness_token_issue225(:'w', :'th');" | Q -v w="$W" -v th="$TH" -f - 2>&1)"
  case "$TR" in *'"ok": true'*) echo "   login token set (only its SHA-512 is stored)";; *token_reused*) echo "   login token already set";; *) echo "FAIL: token: $(printf '%s' "$TR" | tr '\n' ' ' | head -c 200)"; RC=4; continue;; esac
  UNIT="$UNITDIR/$SVC.service"
  cat >"$UNIT.new" <<UNIT
[Unit]
Description=ANEXOMAIL org witness $I (independent cosigner of company audit heads)
After=network-online.target anexomail-rust.service
Wants=network-online.target

[Service]
User=$USR
Group=$USR
EnvironmentFile=$ENVF
ExecStart=$BIN run
Restart=always
RestartSec=10
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=read-only
PrivateTmp=true
ReadWritePaths=$STATE
CapabilityBoundingSet=
RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX
SystemCallArchitectures=native
LockPersonality=true
ProtectKernelTunables=true
ProtectControlGroups=true

[Install]
WantedBy=multi-user.target
UNIT
  UCH=0; cmp -s "$UNIT.new" "$UNIT" 2>/dev/null || { mv -f "$UNIT.new" "$UNIT"; UCH=1; systemctl daemon-reload; }; rm -f "$UNIT.new"
  systemctl enable "$SVC" >/dev/null 2>&1
  if [ "$CHANGED" = 1 ] || [ "$UCH" = 1 ] || ! systemctl is-active "$SVC" >/dev/null 2>&1; then systemctl restart "$SVC"; sleep 4; fi
  echo "== org witness 3/3: proof for instance $I"
  systemctl is-active "$SVC" >/dev/null 2>&1 && echo "   service $SVC: active" || { echo "FAIL: service $SVC is not active"; journalctl -u "$SVC" -n 6 --no-pager 2>/dev/null | cut -c1-200; RC=5; continue; }
  JV="$(RUNAS "$BIN" journal-verify 2>&1)"; echo "   $JV"
  echo "   witness $W, key fingerprint $FP, mirror: $(grep -q '^ORG_WITNESS_MIRROR=' "$ENVF" && echo ON || echo off)"
done
echo "org witness: done (rc=$RC). Old binaries are kept as $BIN.bak.*; to stop one instance: systemctl disable --now anexomail-org-witness-<a|b>"
exit "$RC"
