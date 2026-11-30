#!/usr/bin/env bash
# B12 step F wired test (no server touched): the Caddy edit on a sample Caddyfile shaped like his (anexomail.com block with handle /api/chat/* and /api/*).
# Proves: first run inserts ONE route before /api/chat/*, second run says SAME and changes nothing, a file without the block STOPs, other blocks stay byte for byte.
set -uo pipefail
D="$(cd "$(dirname "$0")/.." && pwd)"; W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
cat >"$W/Caddyfile" <<'CF'
founderworkspace.anexomail.com {
	reverse_proxy 127.0.0.1:3300
}
anexomail.com {
	encode zstd gzip
	handle /api/chat/* {
		reverse_proxy 127.0.0.1:3200
	}
	handle /api/* {
		reverse_proxy 127.0.0.1:3000
	}
	reverse_proxy 127.0.0.1:3000
}
admindesk.anexomail.com {
	reverse_proxy 127.0.0.1:4400
}
CF
cp "$W/Caddyfile" "$W/orig"; FAIL=0
ok() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; FAIL=1; fi; }
CADDY_TEST=1 CADDYFILE="$W/Caddyfile" BACKUPS="$W/bk" bash "$D/scripts/wkd-caddy.sh" >"$W/out1" 2>&1
ok "first run plans one insert" "grep -q 'TEST MODE' $W/out1 && [ \$(grep -c '^   >' $W/out1) -eq 4 ]"
ok "test mode never edits the file" "cmp -s $W/Caddyfile $W/orig"
python3 -I - "$D" "$W" <<'PY'
import re,subprocess,sys,os
d,w=sys.argv[1],sys.argv[2]
# apply for real into a copy by running the python part through a tiny wrapper: emulate = run script with CADDY_TEST then patch via its diff is not possible, so call the heredoc code directly
src=open(d+"/scripts/wkd-caddy.sh").read(); code=src.split("<<'PY'\n",1)[1].split("\nPY\n",1)[0]
open(w+"/ins.py","w").write(code)
PY
python3 -I "$W/ins.py" "$W/Caddyfile" "$W/new" >"$W/o2"; ok "insert word" "grep -q INSERT $W/o2"
ok "route sits before the chat route, inside anexomail.com" "python3 -I - $W/new <<'P'
import re,sys
s=open(sys.argv[1]).read(); a=s.index('anexomail.com {'); r=s.index('handle /.well-known/openpgpkey/*'); c=s.index('handle /api/chat/*'); b=s.index('admindesk.anexomail.com {')
sys.exit(0 if a<r<c<b and s.count('openpgpkey/*')==1 else 1)
P"
ok "other blocks unchanged" "[ \"\$(sed -n '1,3p' $W/new)\" = \"\$(sed -n '1,3p' $W/orig)\" ] && tail -3 $W/new | cmp -s - <(tail -3 $W/orig)"
python3 -I "$W/ins.py" "$W/new" "$W/new2" >"$W/o3"; ok "second run is SAME" "grep -q SAME $W/o3 && cmp -s $W/new $W/new2"
printf 'other.com {\n}\n' >"$W/nb"; python3 -I "$W/ins.py" "$W/nb" "$W/x" >"$W/o4"; ok "no anexomail.com block = STOP" "grep -q STOP $W/o4"
[ $FAIL -eq 0 ] && echo "WKD CADDY SIM: ALL OK" || { echo "WKD CADDY SIM: FAILED"; exit 1; }
