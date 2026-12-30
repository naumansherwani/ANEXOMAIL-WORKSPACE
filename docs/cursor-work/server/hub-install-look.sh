#!/usr/bin/env bash
# LOOK ONLY (his 31 Dec 2026 03:25 word: "LAST 6HOURS SE YEH STUCK HAI COMMAND ... NOTE KER LO"). Shows at which line the Hub WEB install stands and what it waits for.
# Changes nothing, stops nothing, restarts nothing. Prints no key, no token, no database address.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/hub-install-look.sh)
set -u
hide() { sed -E 's#(postgres(ql)?://)[^ ]+#\1(hidden)#g; s#(Bearer|apikey|password|token|secret)[=: ]+[^ ]+#\1 (hidden)#Ig' | cut -c1-200; }
echo "== 1. the newest Hub install logs"
for L in $(ls -t /var/log/anexomail-desk-install/install-*.log 2>/dev/null | head -3); do
  echo "-- $L  last written: $(date -r "$L" '+%d %b %H:%M:%S')"; tail -6 "$L" | hide
done
echo "== 2. what is running for it now (age, state, what the kernel waits on, program)"
ps -eo pid,ppid,etime,stat,wchan:24,args --sort=start_time | grep -E 'desk-install|cp-install|cr-install|cargo|rustc|git (-C|fetch|show)|curl .*4400|hub-host|desk-sql' | grep -v -E 'grep|hub-install-look' | hide | head -20
echo "== 3. the Hub itself, each question with a limit of 5 seconds"
for P in health key; do echo "   /desk/v1/$P: $(curl -s -o /dev/null --max-time 5 -w '%{http_code} in %{time_total}s' -H 'Host: commandcenteros.anexomail.com' "http://127.0.0.1:4400/desk/v1/$P")"; done
echo "   service: $(systemctl is-active anexomail-desk) since $(systemctl show -p ActiveEnterTimestamp --value anexomail-desk)"
echo "== 4. room and memory"
df -h / /opt 2>/dev/null | awk 'NR==1||!s[$1]++' | cut -c1-100; free -h | head -2
echo "== done (nothing changed)"
