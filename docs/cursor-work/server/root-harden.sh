#!/usr/bin/env bash
# root-harden.sh: the root threat, the parts that can be fixed on this server now (K11.2 ROOT-2, ROOT-3, ROOT-4; his 28 Dec 2026 02:54 + 02:55 words).
# MODE=plan (default) prints what would change and changes nothing. MODE=apply changes it and writes a rollback file. MODE=rollback reads that file.
#   git -C /opt/anexomail-web fetch -q origin main && MODE=plan bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/root-harden.sh) 2>&1 | tail -40
# What it does:
#   ROOT-2 keys_fix  : every key file under the Anexomail folders gets 0600 (a public value file mesh.pub keeps 0644) and its folder 0700 when the folder
#                      holds only secrets; the OWNER is never changed (a file owned by another user is shown, never moved blind).
#   ROOT-3 ptrace_fix: kernel.yama.ptrace_scope = 3, now and after every reboot (/etc/sysctl.d/90-anexomail-ptrace.conf). From then on no program, root
#                      included, can attach to another program or read its memory (/proc/<pid>/mem, process_vm_readv), so a key held in a running
#                      program's memory can not be copied out. It can not be lowered until a reboot. Reading /proc/<pid>/environ still works (a READ
#                      access, not an attach), so the look scripts keep working.
#   ROOT-4 tpm_plan  : says whether this machine has a TPM chip; sealing a key to it needs the engine under systemd (ROOT-5), so nothing is sealed here.
#   ROOT-7 ssh_fix   : (his 28 Dec 2026 03:29 word "MAN NAHI KHAREED SAKTA HOON TOH YEH MASLA SOLVE KERO KE KOI BHI NAHI PHER SAKAY") nobody can become
#                      root from the internet with a password: root signs in only with a key, password and keyboard sign-in off. It applies ONLY
#                      when /root/.ssh/authorized_keys holds a key AND the last root sign-in on record was made with a key, so Aap can never be
#                      locked out; existing sessions stay open (reload, not restart); a failed sshd check removes the file at once.
#   ROOT-8 secrets   : the settings files that hold the database and service keys (.env) are readable only by their owner; public certificates
#                      (cert.pem, fullchain, chain, .crt) are left as they are, they are public by design.
# Honest limit (ROOT-6): without a hardware chip, root itself can still read a key FILE at rest; ROOT-7 closes the road to root from outside,
# ROOT-5 takes the engine off root, ROOT-3 closes the memory of running programs.
set -u
MODE="${MODE:-plan}"
STAMP="$(date +%Y%m%d-%H%M%S)"
BK="/root/anexomail-backups"
RB="${ROLLBACK:-$BK/root-harden-$STAMP.rollback}"
DIRS="${DIRS:-/var/lib/anexomail /etc/anexomail /var/lib/anexomail-desk /var/lib/anexomail-founder}"
ENVS="${ENVS:-/opt/anexomail-rust/.env /opt/anexomail-web/.env /opt/anexomail/.env}"
SSHD_DROP="${SSHD_DROP:-/etc/ssh/sshd_config.d/00-anexomail-harden.conf}"
SSHD_BRAKE="${SSHD_BRAKE:-/etc/ssh/sshd_config.d/01-anexomail-brake.conf}"
UNITS_DIR="${UNITS_DIR:-/etc/systemd/system}"
AUTHKEYS="${AUTHKEYS:-/root/.ssh/authorized_keys}"
SSHD_MAIN="${SSHD_MAIN:-/etc/ssh/sshd_config}"
case "$MODE" in plan|apply|rollback) ;; *) echo "FAIL: MODE must be plan, apply or rollback"; exit 2;; esac
[ "$(id -u)" = 0 ] || { echo "FAIL: run as root"; exit 2; }

if [ "$MODE" = rollback ]; then
  # every apply wrote its own file: all of them are read, newest first, so a second apply never hides what the first one changed
  FILES="${ROLLBACK:-$(ls -1t $BK/root-harden-*.rollback 2>/dev/null)}"
  [ -n "$FILES" ] || { echo "FAIL: no rollback file"; exit 2; }
  echo "== rollback from: $(echo $FILES | tr ' ' '\n' | wc -l) file(s)"
  for D in "$SSHD_DROP" "$SSHD_BRAKE"; do if [ -f "$D" ]; then rm -f "$D"; { systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null; }; echo "   removed $D, sign-in back as before"; fi; done
  for F in $FILES; do [ -s "$F" ] && cat "$F"; done | while read -r kind a b; do
    case "$kind" in
      mode) [ -e "$b" ] && chmod "$a" "$b" && echo "   chmod $a $b";;
      acl) [ -e "$b" ] && { setfacl -b "$b" 2>/dev/null; chmod "$a" "$b"; } && echo "   reader list removed, chmod $a $b";;
      sysctl) rm -f /etc/sysctl.d/90-anexomail-ptrace.conf && echo "   removed /etc/sysctl.d/90-anexomail-ptrace.conf (ptrace scope 3 stays until the next reboot; the kernel does not allow lowering it)";;
    esac
  done
  echo "DONE: rollback finished."; exit 0
fi

[ "$MODE" = apply ] && { mkdir -p "$BK" && chmod 700 "$BK" && : > "$RB" && chmod 600 "$RB"; }
hc(){ curl -s -o /dev/null -w '%{http_code}' --max-time 6 "$1" 2>/dev/null; }
# what answered BEFORE the change: only a program that answered before and stops answering after puts the modes back
H0="$(hc http://127.0.0.1:3200/rpc/health)"; W0="$(hc http://127.0.0.1:3000/health)"; B0="$(hc http://127.0.0.1:3100/health)"
changes=0

keys_fix() {
  echo "== ROOT-2 key files (owner never changed; contents never read)"
  for d in $DIRS; do
    [ -d "$d" ] || continue
    find "$d" -maxdepth 3 -type f \( -iname '*key*' -o -iname '*seed*' -o -iname '*.pem' -o -iname '*secret*' -o -iname 'mesh.pub' \) 2>/dev/null | while read -r f; do
      # a certificate is public by design (every visitor receives it): left as it is
      case "$(basename "$f")" in *cert*.pem|fullchain*.pem|chain*.pem|*.crt) continue;; esac
      case "$f" in *.rs|*.rs.bak*|*.bak.*) continue;; esac
      cur="$(stat -c '%a' "$f")"; own="$(stat -c '%U' "$f")"
      want=600; case "$(basename "$f")" in mesh.pub|*.pub|*public*) want=644;; esac
      # a file shared with a program's group (group not root, group may read) keeps that group read: only the world loses access, nothing breaks
      grp="$(stat -c '%G' "$f")"
      if [ "$want" = 600 ] && [ "$grp" != root ] && [ "$((8#$cur & 8#040))" -ne 0 ]; then want=640; fi
      if [ "$cur" != "$want" ] && [ "$((8#$cur & 8#077))" -gt "$((8#$want & 8#077))" ]; then
        echo "   $f  owner $own  mode $cur -> $want"
        if [ "$MODE" = apply ]; then echo "mode $cur $f" >> "$RB"; chmod "$want" "$f"; fi
      fi
    done
  done
  echo "   (a line above = a file that was open to more users than its owner; no line = already right)"
}

# can_read USER FILE: opens the file for reading as that user and reads nothing. A mode-bit test (test -r of some
# coreutils builds) does not see a reader list, which made ROOT-9 and ROOT-11 put the files back for nothing.
can_read() { runuser -u "$1" -- sh -c 'exec 3<"$1"' sh "$2" 2>/dev/null; }
# sshlog DAYS: the sign-in lines, each ONCE, only from the real sshd program (journald's trusted program path; any local user can write a line NAMED
# "sshd" with logger). Fallbacks: the program name, then the log files with their prefix removed.
sshlog() { local o d="${1:-30}"; o="$(journalctl _EXE=/usr/sbin/sshd _EXE=/usr/lib/openssh/sshd-session _EXE=/usr/lib/openssh/sshd-auth --since "-${d}d" -q -o cat 2>/dev/null)"
  [ -n "$o" ] || o="$(journalctl _COMM=sshd _COMM=sshd-session _COMM=sshd-auth --since "-${d}d" -q -o cat 2>/dev/null)"
  if [ -n "$o" ]; then printf '%s\n' "$o"; else cat /var/log/auth.log.1 /var/log/auth.log 2>/dev/null | sed -nE 's/^[^]]*sshd(-session|-auth)?\[[0-9]+\]: //p'; fi; }
env_fix() {
  echo "== ROOT-8 settings files with secrets (.env: database and service keys)"
  # programs under another user keep reading their file through a named reader list (POSIX ACL, works at once, no restart);
  # every other user of the server is shut out. Readers = users of the running programs + User= of our service files.
  readers="$( { ps -eo user:40=,comm= 2>/dev/null | awk '$2 ~ /^(node|bun|PM2|anexomail|polar-rust|org-witness|control-plane)/ {print $1}'
               grep -hsE '^[[:space:]]*User=' "$UNITS_DIR"/anexomail*.service "$UNITS_DIR"/polar*.service "$UNITS_DIR"/org-witness*.service "$UNITS_DIR"/control-plane*.service 2>/dev/null | sed 's/.*User=//; s/[[:space:]]//g'; } \
             | grep -vxE 'root|' | sort -u | while read -r u; do id -u "$u" >/dev/null 2>&1 && echo "$u"; done | tr '\n' ' ')"
  for f in $ENVS; do
    [ -f "$f" ] || continue
    cur="$(stat -c '%a' "$f")"; own="$(stat -c '%U' "$f")"
    [ "$((8#$cur & 8#007))" -eq 0 ] && continue
    if [ "$own" != root ]; then echo "   kept $f (owner $own, not root) - shown to Claude"; continue; fi
    # who can really read it TODAY (a folder above may already shut them out); only those keep reading after the change
    can=""; for u in $readers; do runuser -u "$u" -- true 2>/dev/null || { can="?"; break; }; can_read "$u" "$f" && can="$can $u "; done
    if [ "$can" = "?" ]; then echo "   kept $f (the read test could not run as another user) - shown to Claude"; continue; fi
    if [ -z "$can" ]; then
      echo "   $f  mode $cur -> 600 (read test: no program under another user can reach it today, so none loses it)"
      if [ "$MODE" = apply ]; then echo "mode $cur $f" >> "$RB"; chmod 600 "$f"; echo "   PROOF env: $f mode $(stat -c '%a' "$f"), only root"; fi
      continue
    fi
    readers_f="$(echo $can)"
    if ! command -v setfacl >/dev/null 2>&1; then echo "   kept $f (programs under another user and no setfacl on this server) - shown to Claude"; continue; fi
    echo "   $f  mode $cur -> 640 + reader list: $readers_f(every other user shut out)"
    [ "$MODE" = apply ] || continue
    echo "acl $cur $f" >> "$RB"
    spec="m::r"; for u in $readers_f; do spec="$spec,u:$u:r"; done
    if ! { chmod 640 "$f" && setfacl -m "$spec" "$f"; }; then setfacl -b "$f" 2>/dev/null; chmod "$cur" "$f"; echo "   !! reader list refused on $f; put back"; continue; fi
    lost=""; for u in $readers_f; do can_read "$u" "$f" || lost="$lost $u"; done
    if [ -n "$lost" ]; then setfacl -b "$f" 2>/dev/null; chmod "$cur" "$f"; echo "   !! $f: could not be read by$lost after the change; put back"; continue; fi
    echo "   PROOF env: $f every reader can still read it, mode $(stat -c '%a' "$f"), others: none"
  done
  echo "   (a line above = a secrets file every user of the server could read; no line = already right)"
}

ssh_brake() {
  echo "== ROOT-7a password sign-in brake (works with password sign-in, never locks Aap out)"
  command -v sshd >/dev/null 2>&1 || { echo "   no sshd here"; return; }
  conf="$(sshd -T 2>/dev/null)"
  lgt="$(printf '%s\n' "$conf" | awk '$1=="logingracetime"{print $2}')"
  pep="$(printf '%s\n' "$conf" | awk '$1=="permitemptypasswords"{print $2}')"
  psp="$(printf '%s\n' "$conf" | awk '$1=="persourcepenalties"{print $2}')"
  fails="$(sshlog 7 | grep -c '^Failed password for root')"
  echo "   now: logingracetime $lgt, permitemptypasswords $pep, persourcepenalties ${psp:-not offered by this sshd}; failed password tries on root in 7 days (each counted once): $fails"
  lines="PermitEmptyPasswords no
LoginGraceTime 120
MaxAuthTries 4"
  [ -n "$psp" ] && lines="$lines
PerSourcePenalties yes"
  if [ -f "$SSHD_BRAKE" ] && [ "$(grep -v '^#' "$SSHD_BRAKE")" = "$lines" ]; then echo "   already set"; return; fi
  echo "   plan: $SSHD_BRAKE with: $(printf '%s' "$lines" | tr '\n' ';') (an address that keeps failing waits longer each time; Aap's own sign-in unchanged)"
  [ "$MODE" = apply ] || return
  grep -qiE '^[[:space:]]*Include[[:space:]]+/etc/ssh/sshd_config\.d/' "$SSHD_MAIN" 2>/dev/null || { echo "   STOP: sshd_config does not read sshd_config.d; nothing changed (shown to Claude)"; return; }
  { echo "# K11.2 ROOT-7a (his 28 Dec 2026 03:41 word): brake on password guessing; LoginGraceTime 120 by his 29 Dec 03:48 word (30 s closed his own sign-in while he typed the key passphrase)"; printf '%s\n' "$lines"; } > "$SSHD_BRAKE"
  chmod 644 "$SSHD_BRAKE"
  if ! sshd -t 2>/dev/null; then rm -f "$SSHD_BRAKE"; echo "   !! sshd refused the brake; file removed, nothing changed"; return; fi
  echo "sshconf 0 0" >> "$RB"
  systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null
  echo "   PROOF brake: $(sshd -T 2>/dev/null | grep -E '^(logingracetime|maxauthtries|permitemptypasswords|persourcepenalties) ' | tr '\n' ' ')"
}

ssh_fix() {
  echo "== ROOT-7 sign-in to the server: key only, no password from the internet"
  command -v sshd >/dev/null 2>&1 || { echo "   no sshd here"; return; }
  conf="$(sshd -T 2>/dev/null)"
  prl="$(printf '%s\n' "$conf" | awk '$1=="permitrootlogin"{print $2}')"
  pwa="$(printf '%s\n' "$conf" | awk '$1=="passwordauthentication"{print $2}')"
  kbd="$(printf '%s\n' "$conf" | awk '$1=="kbdinteractiveauthentication"{print $2}')"
  echo "   now: permitrootlogin $prl, passwordauthentication $pwa, kbdinteractiveauthentication $kbd"
  case "$prl" in prohibit-password|without-password|no) ok_prl=1;; *) ok_prl=0;; esac
  if [ "$ok_prl" = 1 ] && [ "$pwa" = no ] && [ "$kbd" = no ]; then echo "   already key only"; return; fi
  keys=0; [ -r "$AUTHKEYS" ] && keys="$(grep -cE '^[[:space:]]*(ssh-ed25519|ssh-rsa|ecdsa-sha2-|sk-ssh-ed25519|sk-ecdsa-sha2-)' "$AUTHKEYS" 2>/dev/null)"
  logs="$(sshlog 30 | grep -oE '^Accepted (publickey|password|keyboard-interactive/pam) for root')"
  pk="$(printf '%s\n' "$logs" | grep -c publickey)"; pw="$(printf '%s\n' "$logs" | grep -cE 'password|keyboard')"
  last="$(printf '%s\n' "$logs" | grep . | tail -1 | awk '{print $2}')"
  echo "   keys for root: $keys; root sign-ins on record: with a key $pk, with a password $pw; the last one: ${last:-none on record}"
  if [ "${keys:-0}" -lt 1 ]; then echo "   STOP: no key for root, turning passwords off would lock Aap out; nothing changed (HIS WORD NEEDED: add a key first)"; return; fi
  if [ "$last" != publickey ]; then echo "   WAITS: the last root sign-in on record was with a password, so turning passwords off now would lock Aap out; the sign-in rule is not changed (HIS WORD NEEDED: sign in once with the key, then run this line again; everything else on this line is applied)"; return; fi
  echo "   plan: $SSHD_DROP with PermitRootLogin prohibit-password, PasswordAuthentication no, KbdInteractiveAuthentication no (sessions stay open)"
  [ "$MODE" = apply ] || return
  grep -qiE '^[[:space:]]*Include[[:space:]]+/etc/ssh/sshd_config\.d/' "$SSHD_MAIN" 2>/dev/null || { echo "   STOP: sshd_config does not read sshd_config.d; nothing changed (shown to Claude)"; return; }
  printf '%s\n' "# K11.2 ROOT-7 (his 28 Dec 2026 03:29 word): root signs in only with a key; first match wins, so this file is read first" \
    "PermitRootLogin prohibit-password" "PasswordAuthentication no" "KbdInteractiveAuthentication no" > "$SSHD_DROP"
  chmod 644 "$SSHD_DROP"
  if ! sshd -t 2>/dev/null; then rm -f "$SSHD_DROP"; echo "   !! sshd refused the new setting; file removed, nothing changed"; return; fi
  echo "sshconf 0 0" >> "$RB"
  systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null
  now="$(sshd -T 2>/dev/null | grep -E '^(permitrootlogin|passwordauthentication|kbdinteractiveauthentication) ' | tr '\n' ' ')"
  echo "   PROOF ssh: $now"
}

ptrace_fix() {
  echo "== ROOT-3 ptrace scope"
  cur="$(sysctl -n kernel.yama.ptrace_scope 2>/dev/null || echo none)"
  if [ "$cur" = none ]; then echo "   this kernel has no Yama module; nothing to set (shown to Claude)"; return; fi
  echo "   now: $cur"
  if [ "$cur" != 3 ] || [ ! -f /etc/sysctl.d/90-anexomail-ptrace.conf ]; then
    echo "   plan: kernel.yama.ptrace_scope = 3 now and in /etc/sysctl.d/90-anexomail-ptrace.conf"
    if [ "$MODE" = apply ]; then
      echo "sysctl 0 0" >> "$RB"
      printf '%s\n' "# K11.2 ROOT-3 (his 28 Dec 2026 word): no program, root included, may attach to another program or read its memory" "kernel.yama.ptrace_scope = 3" > /etc/sysctl.d/90-anexomail-ptrace.conf
      chmod 644 /etc/sysctl.d/90-anexomail-ptrace.conf
      sysctl -q -w kernel.yama.ptrace_scope=3 && echo "   set: $(sysctl -n kernel.yama.ptrace_scope)"
    fi
  else
    echo "   already 3 and kept after a reboot"
  fi
}

tpm_plan() {
  echo "== ROOT-4 TPM chip"
  if [ -e /dev/tpmrm0 ] || [ -e /dev/tpm0 ]; then
    echo "   a TPM chip is present: keys can be sealed to it with systemd-creds once the engine runs under systemd (ROOT-5)"
  else
    echo "   no TPM chip on this machine: a key sealed with the host key would still be readable by root, so nothing is sealed (honest limit ROOT-6)"
  fi
}

keys_fix; env_fix; [ "${SKIP_PTRACE:-}" = 1 ] || ptrace_fix; tpm_plan; [ "${SKIP_SSH:-}" = 1 ] || { ssh_brake; ssh_fix; }
if [ "$MODE" = apply ]; then
  echo "== proof"
  echo "   ptrace scope now: $(sysctl -n kernel.yama.ptrace_scope 2>/dev/null)"
  P="$(pgrep -x anexomail-rust 2>/dev/null | head -1)"
  if [ -n "$P" ]; then
    m="$(python3 -c 'import os,sys
try:
    os.close(os.open("/proc/%s/mem" % sys.argv[1], os.O_RDONLY)); print("open")
except PermissionError: print("refused")
except Exception as e: print("other")' "$P" 2>/dev/null)"
    case "$m" in refused) echo "   PROOF: the engine's memory can not be opened, even by root";; open) echo "   !! the engine's memory could still be opened";; *) echo "   the memory check could not run";; esac
    if tr '\0' '\n' < /proc/"$P"/environ 2>/dev/null | grep -q .; then echo "   PROOF: the look scripts can still read the engine's settings"; fi
  fi
  h="$(hc http://127.0.0.1:3200/rpc/health)"; w="$(hc http://127.0.0.1:3000/health)"; b="$(hc http://127.0.0.1:3100/health)"
  echo "   engine /rpc/health: $H0 -> $h   web /health: $W0 -> $w   old server /health: $B0 -> $b"
  bad=0; for pair in "$H0:$h" "$W0:$w" "$B0:$b"; do [ "${pair%%:*}" = 200 ] && [ "${pair##*:}" != 200 ] && bad=1; done
  if [ "$bad" = 1 ]; then
    echo "   !! a program does not answer after the change: the file modes are put back now"
    while read -r kind a b; do case "$kind" in mode) [ -e "$b" ] && chmod "$a" "$b";; acl) [ -e "$b" ] && { setfacl -b "$b" 2>/dev/null; chmod "$a" "$b"; };; esac; done < "$RB"
  fi
  echo "   rollback file: $RB"
  echo "DONE: applied."
else
  echo "DONE: plan only, nothing was changed. MODE=apply changes it."
fi
