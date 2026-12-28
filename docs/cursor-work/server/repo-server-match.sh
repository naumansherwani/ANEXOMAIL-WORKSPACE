#!/usr/bin/env bash
# REPO = SERVER MATCH, READ ONLY (his 28 Dec 2026 12:39 word: "repo main aur server main difference wali command bhi send kerna hai commit main takay
# pata lagay ke repo aur server samne chal rahay hain yeh zarur send kerna hai her command main yeh qanoon hai").
# Nothing is changed, nothing restarted, no secret printed. For every part of the awam server it says SAME or what differs from origin/main:
#   1 web files (the deploy manifest)   2 old Bun brain   3 Rust engine   4 awam edge   5 org witness   6 awam SQL (applied ledger vs repo)
# Last line: MATCH: ALL SAME, or MATCH: N part(s) differ (the install lines bring them to the repo).
set -uo pipefail
W="${W:-/opt/anexomail-web}"; L="${LEDGER:-/var/lib/anexomail/sql-applied.tsv}"; V=/var/lib/anexomail
git -C "$W" fetch -q origin main 2>/dev/null </dev/null
cd "$W" || { echo "FAIL: $W not found"; exit 2; }
bad=0
say(){ printf '%-14s: %s\n' "$1" "$2"; }

# 1) web files: every manifest file on the server equals origin/main
web="$(python3 - <<'PY'
import hashlib, subprocess
raw = subprocess.run(["git", "show", "origin/main:docs/cursor-work/server/DEPLOY-MANIFEST.txt"], capture_output=True).stdout.decode("utf-8", "replace")
same = diff = miss = 0; names = []
for line in raw.splitlines():
    s = line.strip()
    if not s or s.startswith("#"): continue
    p = s.split()[0]
    want = subprocess.run(["git", "show", "origin/main:" + p], capture_output=True).stdout
    try: got = open(p, "rb").read()
    except OSError: miss += 1; names.append("missing " + p); continue
    if got == want: same += 1
    else: diff += 1; names.append(p)
print(f"same={same} differ={diff} missing={miss}" + (" | " + ", ".join(names[:6]) if names else ""))
PY
)"
case "$web" in *"differ=0 missing=0"*) say "web files" "SAME ($web)";; *) say "web files" "DIFFERENT ($web)"; bad=$((bad+1));; esac

# 2) old Bun brain: the repo Bun server files against the live copy
SRC="${BRAIN_SRC:-/opt/anexomail/src}"; bs=0; bd=0; bm=0; bn=""
for p in $(git ls-tree -r --name-only origin/main server | grep -E '^server/([^/]+|accounts/[^/]+|config/[^/]+|lib/[^/]+|mail/[^/]+|routes/[^/]+)\.ts$' | grep -v '\.test\.ts$'); do
  rel="${p#server/}"; [ -f "$SRC/$rel" ] || { bm=$((bm+1)); bn="$bn $rel"; continue; }
  if [ "$(git show "origin/main:$p" | sha256sum | cut -c1-16)" = "$(sha256sum <"$SRC/$rel" | cut -c1-16)" ]; then bs=$((bs+1)); else bd=$((bd+1)); bn="$bn $rel"; fi
done
if [ $bd = 0 ] && [ $bm = 0 ]; then say "brain (Bun)" "SAME (same=$bs)"; else say "brain (Bun)" "DIFFERENT (same=$bs diff=$bd missing=$bm:$(echo $bn | cut -c1-160))"; bad=$((bad+1)); fi

# 3) Rust engine: the tree last installed here against origin/main (the same formula as pull.sh)
rt="$(git rev-parse origin/main:server/rust 2>/dev/null)"
[ -n "$rt" ] && rt="$({ printf '%s\n' "$rt"; for rf in rust-engine-install.sh cargo_fast_profile.py cargo_migration_deps.py; do git rev-parse "origin/main:docs/cursor-work/server/$rf" 2>/dev/null; done; } | sha1sum | cut -c1-40)"
rh="$(cat "$V/rust-installed.tree" 2>/dev/null)"
hc="$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 http://127.0.0.1:3200/rpc/health 2>/dev/null)"
if [ -n "$rt" ] && [ "$rt" = "$rh" ]; then say "Rust engine" "SAME (tree ${rt:0:12}, /rpc/health $hc)"; else say "Rust engine" "DIFFERENT (installed ${rh:0:12}, repo ${rt:0:12}, /rpc/health $hc)"; bad=$((bad+1)); fi

# 4) awam edge
at="$(git rev-parse origin/main:server/awam-edge 2>/dev/null)"
[ -n "$at" ] && at="$({ printf '%s\n' "$at"; git rev-parse origin/main:docs/cursor-work/server/awam-edge-update.sh 2>/dev/null; } | sha1sum | cut -c1-40)"
ah="$(cat "$V/awam-edge-installed.tree" 2>/dev/null)"
if [ -n "$at" ] && [ "$at" = "$ah" ]; then say "awam edge" "SAME (tree ${at:0:12})"; else say "awam edge" "DIFFERENT (installed ${ah:0:12}, repo ${at:0:12})"; bad=$((bad+1)); fi

# 5) org witness (the formula of pull.sh, including whether the witness b settings exist; their content is never shown)
ot="$(git rev-parse origin/main:server/org-witness 2>/dev/null)"
if [ -n "$ot" ]; then
  ot="$({ printf '%s\n' "$ot"; for owf in $(git show origin/main:server/org-witness/src/main.rs 2>/dev/null | grep -oE '#\[path = "\.\./\.\./rust/[a-z0-9_]+\.rs"\]' | sed -E 's#.*/rust/([a-z0-9_]+\.rs).*#server/rust/\1#' | sort -u) docs/cursor-work/server/org-witness-install.sh; do git rev-parse "origin/main:$owf" 2>/dev/null; done; printf 'witness-b-env=%s\n' "$( [ -s "${ORG_WITNESS_ETC:-/etc/anexomail}/org-witness-b.env" ] && sha1sum <"${ORG_WITNESS_ETC:-/etc/anexomail}/org-witness-b.env" | cut -c1-40 || echo none )"; } | sha1sum | cut -c1-40)"
fi
oh="$(cat "$V/org-witness-installed.tree" 2>/dev/null)"
if [ -n "$ot" ] && [ "$ot" = "$oh" ]; then say "org witness" "SAME (tree ${ot:0:12})"; else say "org witness" "DIFFERENT (installed ${oh:0:12}, repo ${ot:0:12})"; bad=$((bad+1)); fi

# 6) awam SQL: every E-file of the repo is in the applied ledger with the SHA of its file now (a changed file runs again with the SQL line)
sq="$(for f in $(git ls-tree -r --name-only origin/main docs/cursor-work/sql | grep -E '/E[0-9]+_[^/]*\.sql$'); do
  n="$(basename "$f" .sql)"; num="$(echo "$n" | sed -E 's/^E([0-9]+)_.*/\1/')"; [ "$num" -ge 200 ] 2>/dev/null || continue
  s="$(git show "origin/main:$f" | sha256sum | cut -c1-16)"; s2="$(git show "origin/main:$f" | tail -n +2 | sha256sum | cut -c1-16)"
  grep -qE "^$n	($s|$s2)	" "$L" 2>/dev/null || echo "$n"
done)"
if [ -z "$sq" ]; then say "SQL (E200+)" "SAME (every repo file is in the ledger with its current SHA)"; else say "SQL (E200+)" "NOT YET RUN: $(echo $sq | cut -c1-200)"; bad=$((bad+1)); fi

echo "repo commit   : $(git rev-parse --short origin/main) ($(git log -1 --format=%cd --date=format:'%d %b %H:%M' origin/main))"
if [ $bad = 0 ]; then echo "MATCH: ALL SAME (repo and server run the same code)"; else echo "MATCH: $bad part(s) differ: the install lines above bring them to the repo"; fi
