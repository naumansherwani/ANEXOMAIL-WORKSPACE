#!/usr/bin/env bash
# Sandbox test of scripts/desk-mail-install.sh with stub postfix/systemd commands and the REAL scratch PG16 (ad35t, AD43 installed). Three runs: (A) good run, (B) postfix check fails -> full rollback, (C) every address taken -> refused, nothing changed.
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd); W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; export PATH="$W/bin:$PATH"
mkdir -p "$W/bin" "$W/pf" "$W/sd/anexomail-desk.service.d" "$W/bk" "$W/db"
printf 'myhostname = mx.test\ntransport_maps =\n' >"$W/pf/main.cf"; echo "lmtp unix - - n - - lmtp" >"$W/pf/master.cf"; : >"$W/sd/anexomail-desk.service.d/sign.conf"
export PF_DIR="$W/pf" SD_DIR="$W/sd" BK_DIR="$W/bk/b" DBENV="$W/db/db.env" SOCK_PATH="$W/lmtp.sock"
echo "DESK_DB_URL=postgresql://wtest:wtest-local-only@127.0.0.1/ad35t" >"$DBENV"; python3 -c "import socket,sys;s=socket.socket(socket.AF_UNIX);s.bind('$SOCK_PATH')"
real_id=$(command -v id); sed "s|REALID|$real_id|" >"$W/bin/id" <<'S'
#!/usr/bin/env bash
[ "$1" = -u ] && [ "$2" = postfix ] && { echo 106; exit 0; }; [ "$1" = -g ] && [ "$2" = postfix ] && { echo 107; exit 0; }; [ "$1" = anexomail-desk ] && exit 0; exec REALID "$@"
S
cat >"$W/bin/postconf" <<'S'
#!/usr/bin/env bash
M=$PF_DIR/main.cf
case "$1" in -M) echo "lmtp unix - - ${PCH:-n} - - lmtp";; -h) shift; for k in "$@"; do case $k in myhostname) echo mx.test;; transport_maps) sed -n 's/^transport_maps = *//p' $M;; virtual_alias_maps) echo "${TAKEN_MAP:-}";; *) echo;; esac; done;;
 -e) k=${2%% =*}; v=${2#*= }; grep -v "^$k = " $M >$M.n; echo "$k = $v" >>$M.n; mv $M.n $M;; esac
S
cat >"$W/bin/postmap" <<'S'
#!/usr/bin/env bash
if [ "$1" = -q ]; then case "$3" in hash:*desk-transport) grep -q "^$2" "${3#hash:}" && echo "lmtp:unix:x";; *) [ -n "${TAKEN_ALL:-}" ] && echo hit-value;; esac; exit 0; fi; touch "$1.db"
S
cat >"$W/bin/postfix" <<'S'
#!/usr/bin/env bash
[ "$1" = check ] && [ -n "${CHECK_FAIL:-}" ] && { echo "postfix: fatal: bad"; exit 1; }; exit 0
S
printf '#!/usr/bin/env bash\nexit 0\n' >"$W/bin/systemctl"; printf '#!/usr/bin/env bash\necho "desk: LMTP door listening on x"\n' >"$W/bin/journalctl"
cat >"$W/bin/sendmail" <<'S'
#!/usr/bin/env bash
cat >/dev/null; A=${@: -1}; L=${A%@*}; K=$(echo "sim-$$-$RANDOM" | sha256sum | cut -c1-64)
PGPASSWORD=wtest-local-only psql -h 127.0.0.1 -U wtest -d ad35t -Atc "select outcome from desk.mail_ingest('$L','$K','$K','sim',100,'clean','{\"trusted\":false,\"dmarc\":\"unknown\",\"spf\":\"unknown\",\"dkim\":\"unknown\",\"arc\":\"none\",\"from_level\":\"ascii\",\"from_mixed\":false,\"from_confusable\":false,\"links\":0,\"link_mixed\":0,\"link_confusable\":0,\"link_userinfo\":0,\"link_ip\":0,\"link_punycode\":0,\"link_wrapped\":0,\"link_http\":0,\"images_remote\":0,\"images_tracker\":0}'::jsonb)" >/dev/null
S
cat >"$W/bin/psql" <<'S'
#!/usr/bin/env bash
export PGPASSWORD=wtest-local-only; exec /usr/bin/psql "$@"
S
printf '#!/usr/bin/env bash\n[ -z "$SIM_NO_WRITE" ]\n' >"$W/bin/runuser"
chmod +x "$W"/bin/*; command -v /usr/bin/psql >/dev/null || sed -i "s|/usr/bin/psql|$(command -v psql | grep -v $W)|" "$W/bin/psql"
ok=0; bad() { echo "SIM FAIL: $1"; exit 1; }
cp "$W/pf/main.cf" "$W/main.orig"
echo "== A good run"; bash "$HERE/scripts/desk-mail-install.sh" >"$W/a.out" 2>&1; rc=$?; [ $rc = 0 ] || { cat "$W/a.out"; bad "A rc=$rc"; }
grep -q "^OK: the Desk inbound mail door is live" "$W/a.out" || bad "A no OK"; grep -q "desk-transport" "$W/pf/main.cf" || bad "A map not in main.cf"; grep -q "DESK_LMTP_UID=106" "$W/sd/anexomail-desk.service.d/lmtp.conf" || bad "A drop-in"; grep -q "DESK_AUTHSERV=mx.test" "$W/sd/anexomail-desk.service.d/lmtp.conf" || bad "A authserv"
grep -q "lmtp:unix:$SOCK_PATH" "$W/pf/desk-transport" || bad "A map content"; grep -q "PROOF desk mail door" "$W/a.out" || { cat "$W/a.out"; bad "A no proof line"; }
echo "== B postfix check fails -> rollback"; rm -rf "$W/bk/b"; cp "$W/main.orig" "$W/pf/main.cf"; rm -f "$W/pf/desk-transport"*; rm -f "$W/sd/anexomail-desk.service.d/lmtp.conf"
CHECK_FAIL=1 bash "$HERE/scripts/desk-mail-install.sh" >"$W/b.out" 2>&1; rc=$?; [ $rc = 6 ] || { cat "$W/b.out"; bad "B rc=$rc (want 6)"; }
cmp -s "$W/pf/main.cf" "$W/main.orig" || bad "B main.cf not restored"; [ ! -e "$W/sd/anexomail-desk.service.d/lmtp.conf" ] || bad "B drop-in left"; [ ! -e "$W/pf/desk-transport" ] || bad "B map left"; grep -q "ROLLBACK" "$W/b.out" || bad "B no rollback line"
echo "== C addresses that already have a Postfix mapping are HANDED OVER and printed; postmaster abuse dmarc go to the Desk AS THEMSELVES (his order 30 Nov 02:35)"; rm -rf "$W/bk/b"; cp "$W/main.orig" "$W/pf/main.cf"; rm -f "$W/pf/desk-transport"* "$W/sd/anexomail-desk.service.d/lmtp.conf"
printf 'hello@anexomail.com\thello@anexomail.com, f@anexomail.com\npostmaster@anexomail.com\tresolved@anexomail.com\nabuse@anexomail.com\tresolved@anexomail.com\ndmarc@anexomail.com\tresolved@anexomail.com\nleo@anexomail.com\tleo@anexomail.com, f@anexomail.com\n' >"$W/valias"; cp "$W/valias" "$W/valias.orig"
TAKEN_MAP="hash:$W/valias" TAKEN_ALL=1 bash "$HERE/scripts/desk-mail-install.sh" >"$W/c.out" 2>&1; rc=$?; [ $rc = 0 ] || { cat "$W/c.out"; bad "C rc=$rc"; }
grep -q "HAND OVER  resolved@anexomail.com   (until now: hash:$W/valias" "$W/c.out" || bad "C no printed old map"; ! grep -q "leo@\|naumansherwani\|noreply@" "$W/pf/desk-transport" || bad "C touched leo, founder or noreply"; [ "$(wc -l <"$W/pf/desk-transport")" = 7 ] || bad "C want 7 addresses (4 mailboxes + postmaster abuse dmarc), got $(wc -l <"$W/pf/desk-transport")"
for x in postmaster abuse dmarc; do grep -q "^$x@anexomail.com	$x@anexomail.com$" "$W/valias" || bad "C $x not kept as itself"; ! grep -q "^$x@anexomail.com.*resolved@" "$W/valias" || bad "C $x still goes to resolved"; done
grep -q "^hello@anexomail.com	hello@anexomail.com, f@anexomail.com" "$W/valias" || bad "C founder copy of hello touched"; grep -q "^leo@" "$W/valias" || bad "C leo line lost"
echo "== F a failed check after the rewrite puts the alias file back byte for byte"; rm -rf "$W/bk/b"; cp "$W/main.orig" "$W/pf/main.cf"; rm -f "$W/pf/desk-transport"* "$W/sd/anexomail-desk.service.d/lmtp.conf"; cp "$W/valias.orig" "$W/valias"
CHECK_FAIL=1 TAKEN_MAP="hash:$W/valias" TAKEN_ALL=1 bash "$HERE/scripts/desk-mail-install.sh" >"$W/f.out" 2>&1; rc=$?; [ $rc = 6 ] || { cat "$W/f.out"; bad "F rc=$rc"; }; cmp -s "$W/valias" "$W/valias.orig" || { cat "$W/f.out"; diff "$W/valias" "$W/valias.orig"; ls -la "$W/bk/b"; cat -A "$W/bk/b/maps.list"; bad "F alias file not restored"; }
echo "== D chrooted lmtp refused"; rm -rf "$W/bk/b"; PCH=y bash "$HERE/scripts/desk-mail-install.sh" >"$W/d.out" 2>&1; [ $? = 2 ] && grep -q chrooted "$W/d.out" || bad "D"
echo "== E postfix user cannot write the socket (his real failure 30 Nov) -> refuse and roll back"; rm -rf "$W/bk/b"; SIM_NO_WRITE=1 bash "$HERE/scripts/desk-mail-install.sh" >"$W/e.out" 2>&1; rc=$?; [ $rc = 7 ] && grep -q "cannot write the LMTP socket" "$W/e.out" && grep -q ROLLBACK "$W/e.out" || { cat "$W/e.out"; bad "E rc=$rc"; }
echo "SIM OK: good run proves a row, failed check rolls back, the 4 Desk mailboxes are handed over with their old map printed and leo, founder, noreply never touched, chroot refused, a socket Postfix cannot write is refused and rolled back, postmaster abuse dmarc go to the Desk as themselves and a failed check restores the alias file"
