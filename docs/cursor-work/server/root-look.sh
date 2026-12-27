#!/usr/bin/env bash
# root-look.sh: READ ONLY look at the root threat (K11.2 ROOT-1, his 28 Dec 2026 02:54 + 02:55 words "ROOT SE FIX KERO HAMESHA KE LIYE ... YEH BHI GATES KO LIST DO").
# It changes nothing. It prints only names, owners, modes and counts: never a key, a token, an environment value or a file's contents.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/root-look.sh) 2>&1 | tail -60
set -u
echo "== 1 TPM chip (a key sealed to it can not be read off the disk, even by root)"
for d in /dev/tpm0 /dev/tpmrm0; do [ -e "$d" ] && echo "   present: $d" || echo "   absent : $d"; done
if command -v systemd-creds >/dev/null 2>&1; then echo "   systemd-creds has-tpm2: $(systemd-creds has-tpm2 2>&1 | tr '\n' ' ' | cut -c1-160)"; else echo "   systemd-creds: not installed"; fi
echo "== 2 which user runs each program (root = a bug in that program is a bug as root)"
ps -eo user:20,pid,comm --no-headers 2>/dev/null | awk '$3 ~ /anexomail|polar-rust|org-witness|caddy|postfix|master|PM2|node|bun|control-plane|desk/ {print "   "$1"  pid "$2"  "$3}' | sort -u | head -30
echo "== 3 key files: owner, mode, name (the contents are never read)"
for d in /var/lib/anexomail /etc/anexomail /opt/anexomail-rust /opt/anexomail-desk /var/lib/anexomail-desk /var/lib/anexomail-founder /root/.anexomail; do
  [ -d "$d" ] || continue
  find "$d" -maxdepth 3 \( -iname '*key*' -o -iname '*seed*' -o -iname '*.pem' -o -iname '*secret*' -o -iname 'mesh.pub' -o -iname '*.env' \) -type f \
    ! -name '*.rs' ! -name '*.rs.bak*' ! -name '*.bak.*' ! -path '*/src/*' ! -path '*/target/*' 2>/dev/null | head -40 | while read -r f; do
    echo "   $(stat -c '%U:%G %a' "$f" 2>/dev/null)  $f"
  done
done
for f in /opt/anexomail-rust/.env /opt/anexomail-web/.env /opt/anexomail/.env; do [ -f "$f" ] && echo "   $(stat -c '%U:%G %a' "$f")  $f"; done
echo "== 4 kernel guards"
echo "   kernel.yama.ptrace_scope = $(sysctl -n kernel.yama.ptrace_scope 2>/dev/null || echo '?') (3 = no program, root included, can read another program's memory until a reboot)"
echo "   lockdown = $(cat /sys/kernel/security/lockdown 2>/dev/null || echo 'not offered')"
echo "   kernel.kptr_restrict = $(sysctl -n kernel.kptr_restrict 2>/dev/null || echo '?'), kernel.dmesg_restrict = $(sysctl -n kernel.dmesg_restrict 2>/dev/null || echo '?')"
ls /etc/sysctl.d/90-anexomail-ptrace.conf >/dev/null 2>&1 && echo "   /etc/sysctl.d/90-anexomail-ptrace.conf present" || echo "   /etc/sysctl.d/90-anexomail-ptrace.conf absent"
echo "== 5 sign-in to the server"
if command -v sshd >/dev/null 2>&1; then sshd -T 2>/dev/null | grep -E '^(permitrootlogin|passwordauthentication|pubkeyauthentication|kbdinteractiveauthentication) ' | sed 's/^/   /'; fi
echo "   members of sudo: $(getent group sudo 2>/dev/null | cut -d: -f4)"
echo "   keys for root: $(grep -cE '^[[:space:]]*(ssh-ed25519|ssh-rsa|ecdsa-sha2-|sk-)' /root/.ssh/authorized_keys 2>/dev/null || echo 0)"
L="$( { journalctl _COMM=sshd _COMM=sshd-session --since "30 days ago" -q -o cat 2>/dev/null; cat /var/log/auth.log.1 /var/log/auth.log 2>/dev/null; } | grep -oE 'Accepted (publickey|password|keyboard-interactive/pam) for root')"
echo "   root sign-ins in 30 days: with a key $(printf '%s\n' "$L" | grep -c publickey), with a password $(printf '%s\n' "$L" | grep -cE 'password|keyboard'); last: $(printf '%s\n' "$L" | grep . | tail -1 | awk '{print $2}')"
echo "   failed password tries in 30 days: $( { journalctl _COMM=sshd _COMM=sshd-session --since "30 days ago" -q -o cat 2>/dev/null; cat /var/log/auth.log.1 /var/log/auth.log 2>/dev/null; } | grep -c 'Failed password')"
echo "== 6 what the main engine touches (for moving it off root, ROOT-5): open files by folder, listening ports"
P="$(pgrep -x anexomail-rust 2>/dev/null | head -1)"
if [ -n "$P" ]; then
  echo "   engine pid $P user $(ps -o user= -p "$P" 2>/dev/null)"
  ls -l /proc/"$P"/fd 2>/dev/null | awk '{print $NF}' | grep '^/' | grep -v '^/dev/' | sed -E 's#/[^/]+$##' | sort | uniq -c | sort -rn | head -15 | sed 's/^/   /'
  ss -lntupH 2>/dev/null | grep "pid=$P," | awk '{print "   listen "$1" "$5}' | sort -u
else
  echo "   the engine is not running under the name anexomail-rust"
fi
echo "== 7 hardware key store"
echo "   a hardware key store is not part of this server; it would be a purchase (his word)"
echo "DONE: nothing was changed."
