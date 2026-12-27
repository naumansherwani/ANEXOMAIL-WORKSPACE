# SERVER = REPO MATCH LAW (his 27 Dec 2026 22:23 PKT word, STANDING FOREVER, AWAM + FOUNDER + HUB)

His words, copied: "YEH STRICT QANOON HAI YEH AB HER INSTALL MAIN REPO SE MATCH KIYA JAYE GA SERVER AUR REPO MATCH HOGA YEH GATES KO KO QANOON DAI DO YEH QANOON HAI AB SE" and "AJJ KE BAAD YEH QANOON HAI KE REPO MAIN DIFF HAMEHS HER COMMAND MAIN CHECK HOGA YEH GATES KO LAW DAI DO".

Why: his read-only brain-drift-check.sh (27 Dec 22:2x) showed the live old server (Bun :3100, /opt/anexomail/src) is NOT the repo: same=42, diff=13, missing-live=2. The WEB line (pull.sh) compared only the website files, so a fix written in server/routes never reached his server and nobody saw it.

The law:
1. Every WEB install line (pull.sh) prints, every time, read only, a line `== BRAIN MATCH: same=N diff=N missing=N` comparing the repo's server/routes and server/lib with the live old server, and one `!! BRAIN DIFF` line with the file names when they differ. The SHORT SUMMARY carries both, so his paste always shows it.
2. The website files keep their own check (`server==repo: src same= differ= missing=`) and the kernel, engine, edge and witness keep their SAME proofs.
3. A difference is never fixed blind: first a read-only diff of the named files, then a sync installer with backup, build check, one restart, health, proof and restore. Files under his NO TOUCH word (billing-sync.ts, Polar) are shown, never changed without his word.
4. No record may call the server and the repo matched while the last BRAIN MATCH paste shows diff or missing above 0.
5. rules-gate.py SERVER REPO MATCH refuses a commit that removes this file, the pull.sh block, its SHORT SUMMARY line, the automatic brain sync or the no-tail screen (in GATE FOREVER).

## His 27 Dec 2026 22:54 word (copied)
"YEH QANOON BANA DIYA HAI AB SE REPO AUR SERVER KI FILES KO HER COMMAND MAIN MATCH KIYA JAYE, YEH QANOON LIKH DO REPO MAIN AUR YEH TAIL WALA MASLA KERTA HAI, MERE HISAB SE YEH COMMAND HONI CHAIYE HAIN `git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/pull.sh)` FASILA TUM KERO GAY, LEKIN MERA YEH FASILA HAI KE GATES KO BATA DO KE REPO AUR SERVER KA CODES HAMESHA MATCH HOGA."

## What it changed (Claude's decision, in code 27 Dec 2026 23:0x)
6. The WEB line has NO tail: `git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/pull.sh)`. pull.sh writes everything to /root/i9/pull-last.log and puts only one start line and the SHORT SUMMARY on the screen, so nothing is cut off and nothing long has to be copied. If it stops early, the last 25 log lines come to the screen by themselves.
7. Every WEB install compares ALL the Bun server files of the repo (server/*.ts, accounts, config, lib, mail, routes) with the live old server and, when they differ, brain-sync-install.sh brings the live files to the repo by itself: build in a temporary copy first, backup, one restart, health and door proofs (old invite door, old mail sender, old org export, old settings = 410; the two-step door = 404), and every old file back on any failure. Then BRAIN MATCH is counted again.
8. Only routes/billing-sync.ts stays apart (his NO TOUCH word on Polar); BRAIN MATCH names it every time until he gives his word. Files that exist only on the live server (for example lib/leo-brain, lib/rag-memory) are never deleted.
9. The full list of today's differences with the live Chrome facts: docs/claude/BRAIN-DRIFT-27DEC.md.
