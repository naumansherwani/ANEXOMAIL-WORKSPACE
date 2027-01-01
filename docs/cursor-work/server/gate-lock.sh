#!/usr/bin/env bash
# GATE LOCK, THREE LEVELS (his 1 Jan 2027 01:47 word: "YEH TALA ITNA 3 TRIPPLE LEVEL HARD KERO TUMSE HER COMMIT KA HISAB LE").
#   1 before the commit   .githooks/pre-commit   the gate reads the staged files; without "rules-gate: 0 fail" nothing is committed
#   2 on the commit       .githooks/commit-msg   the commit carries a seal made of its own files and of the gate that approved them; other files or no approval = no seal, no commit
#   3 before it leaves    .githooks/pre-push     every commit since the lock is worked out again; one without its right seal and nothing is pushed
# and once more on his server: pull.sh asks "check" before it installs. "hisab" prints every commit since the lock with its seal.
# The seal is no secret: it shows that the approved files are the committed files. A commit made around the hooks has none and is found by 3, by the next gate run and by the server.
START=5209ba7bc254d11206d3702e2ca0242ac0168d24 # the last commit before the lock
GATE=docs/cursor-work/server/rules-gate.py
BY_HIS_WORD=533e496fb0ea8a39af64b9475eafe0acdfa04f5b # ONE commit, by its full number, without a seal: Lovable wrote it by mistake on 1 Jan 2027 14:10; his 14:20 words: docs/claude/state/gate-lock-his-words-01jan.txt
seal() { printf 'anexomail gate lock 1\n%s\n%s\n' "$1" "$2" | sha256sum | cut -d' ' -f1; } # $1 the tree of the commit, $2 the gate file inside that tree
of_tree() { local g; g="$(git rev-parse -q --verify "$1:$GATE")" || return 1; seal "$1" "$g"; }
good() { [ "$(git log -1 --format='%(trailers:key=Gate-Lock,valueonly)' "$1" | tr -d ' \n')" = "$(of_tree "$(git rev-parse "$1^{tree}")")" ]; }
case "${1:-}" in
  approve) mkdir -p "$(git rev-parse --git-dir)" && of_tree "$(git write-tree)" >"$(git rev-parse --git-dir)/gate-approved" ;;
  stamp) # $2 = the file with the words of the commit
    s="$(of_tree "$(git write-tree)")" || exit 1; f="$(git rev-parse --git-dir)/gate-approved"
    [ "$(cat "$f" 2>/dev/null)" = "$s" ] || { echo "GATE LOCK 2: these files were not approved by the gate, nothing was committed." >&2; exit 1; }
    rm -f "$f"; sed -i '/^Gate-Lock: /d' "$2"; git interpret-trailers --in-place --trailer "Gate-Lock: $s" "$2" ;;
  check) # $2 = the commit to start from backwards (HEAD by default)
    if ! git cat-file -e "$START" 2>/dev/null; then good "${2:-HEAD}" && { echo "GATE LOCK: 1 commit read (a short copy of the history), 1 sealed, 0 without"; exit 0; }; echo "GATE LOCK: no right seal on ${2:-HEAD}"; exit 1; fi
    n=0; bad=0; git merge-base --is-ancestor "$START" "${2:-HEAD}" 2>/dev/null || { echo "GATE LOCK: the commit is not built on the locked line"; exit 1; }
    word=0; for c in $(git rev-list "$START..${2:-HEAD}"); do [ "$c" = "$BY_HIS_WORD" ] && { word=1; continue; }; n=$((n+1)); good "$c" || { bad=$((bad+1)); echo "GATE LOCK: no right seal on $(git log -1 --format='%h %s' "$c" | cut -c1-120)"; }; done
    echo "GATE LOCK: $n commits since the lock, $((n-bad)) sealed, $bad without$([ "$word" = 1 ] && echo ", 1 more by his own word")"; [ "$bad" = 0 ] ;;
  hisab) for c in $(git rev-list --reverse "$START..${2:-HEAD}"); do good "$c" && r=SEALED || r='NO SEAL'; [ "$c" = "$BY_HIS_WORD" ] && r='HIS WORD'; TZ=Asia/Karachi git log -1 --date=format-local:'%d %b %Y %H:%M' --format="$r | %h | %ad | %s" "$c" | cut -c1-170; done ;;
  *) echo "usage: gate-lock.sh approve | stamp <file> | check [commit] | hisab [commit]"; exit 2 ;;
esac
