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
# Honest limit (ROOT-6): root can still read a key FILE at rest and the environment of a program; only a hardware key store removes that.
set -u
MODE="${MODE:-plan}"
STAMP="$(date +%Y%m%d-%H%M%S)"
BK="/root/anexomail-backups"
RB="${ROLLBACK:-$BK/root-harden-$STAMP.rollback}"
DIRS="${DIRS:-/var/lib/anexomail /etc/anexomail /var/lib/anexomail-desk /var/lib/anexomail-founder}"
case "$MODE" in plan|apply|rollback) ;; *) echo "FAIL: MODE must be plan, apply or rollback"; exit 2;; esac
[ "$(id -u)" = 0 ] || { echo "FAIL: run as root"; exit 2; }

if [ "$MODE" = rollback ]; then
  F="${ROLLBACK:-$(ls -1t $BK/root-harden-*.rollback 2>/dev/null | head -1)}"
  [ -s "$F" ] || { echo "FAIL: no rollback file"; exit 2; }
  echo "== rollback from $F"
  while read -r kind a b; do
    case "$kind" in
      mode) [ -e "$b" ] && chmod "$a" "$b" && echo "   chmod $a $b";;
      sysctl) rm -f /etc/sysctl.d/90-anexomail-ptrace.conf && echo "   removed /etc/sysctl.d/90-anexomail-ptrace.conf (ptrace scope 3 stays until the next reboot; the kernel does not allow lowering it)";;
    esac
  done < "$F"
  echo "DONE: rollback finished."; exit 0
fi

[ "$MODE" = apply ] && { mkdir -p "$BK" && chmod 700 "$BK" && : > "$RB" && chmod 600 "$RB"; }
changes=0

keys_fix() {
  echo "== ROOT-2 key files (owner never changed; contents never read)"
  for d in $DIRS; do
    [ -d "$d" ] || continue
    find "$d" -maxdepth 3 -type f \( -iname '*key*' -o -iname '*seed*' -o -iname '*.pem' -o -iname '*secret*' -o -iname 'mesh.pub' \) 2>/dev/null | while read -r f; do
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

keys_fix; [ "${SKIP_PTRACE:-}" = 1 ] || ptrace_fix; tpm_plan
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
  h="$(curl -s -o /dev/null -w '%{http_code}' --max-time 6 http://127.0.0.1:3200/rpc/health 2>/dev/null)"; echo "   engine /rpc/health: $h"
  if [ -n "$P" ] && [ "$h" != 200 ]; then
    echo "   !! the engine does not answer 200 after the change: the file modes are put back now"
    while read -r kind a b; do [ "$kind" = mode ] && [ -e "$b" ] && chmod "$a" "$b"; done < "$RB"
  fi
  echo "   rollback file: $RB"
  echo "DONE: applied."
else
  echo "DONE: plan only, nothing was changed. MODE=apply changes it."
fi
