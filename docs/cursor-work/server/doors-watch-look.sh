#!/usr/bin/env bash
# THE WATCH OF THE DATABASE DOORS, READ ONLY (his 1 Jan 2027 13:04 word: "YEH PEHRE KA PEHLA CHAKKAR BAKI KO THEEK KER KE GREEN KERO"). It changes nothing and prints no secret.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/doors-watch-look.sh)
set -uo pipefail
echo "== PEHRA: sirf padha, kuch nahi badla"
python3 -I - "${TECHWATCH_STATE:-/etc/anexomail/techwatch-state.json}" <<'P'
import json, sys, time
try: s = json.load(open(sys.argv[1]))
except (OSError, ValueError): print("pehre ki file abhi nahi bani"); raise SystemExit
pk = lambda t: time.strftime("%d %b %Y %H:%M PKT", time.gmtime(t + 5 * 3600)) if t else "abhi nahi"
t = s.get("doors_last") or 0
print("poora chakkar aakhri dafa:", pk(s.get("last_round") or 0))
print("darwazon ka chakkar aakhri dafa:", pk(t), "| mohar-band:", s.get("doors_sealed", "-"), "| narm:", s.get("doors_soft", "-"), "| bina jawab:", s.get("doors_missed", 0))
print("khuli khabrein darwazon ki:", sum(1 for k in s.get("open", []) if k.startswith("iron:")), "| mail jo intezar mein hai:", len(s.get("queue", [])))
print("PEHRA: " + ("GREEN, darwazay lohay ke hain" if t > time.time() - 2 * 3600 and s.get("doors_soft") == 0 and not s.get("doors_missed") else "abhi GREEN nahi (engine ke start ke 5 minute baad dobara dekhein)"))
P
for f in /root/.pm2/logs/anexomail-rust-error.log /root/.pm2/logs/anexomail-rust-out.log; do [ -r "$f" ] && tail -n 6000 "$f" | grep -F "[techwatch]"; done | tail -5 | cut -c1-200 | sed 's/^/   /'
echo "== khatam"
