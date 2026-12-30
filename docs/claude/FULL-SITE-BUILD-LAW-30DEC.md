# FULL SITE BUILD LAW (his 30 Dec 2026 09:05 PKT word, STANDING)

The risk: "Poori website ka final build yahan nahi chal sakta, Aap ki WEB line pehla asli build hogi." His words: "YEH KHAATRA ROOT SE FIX KERO IS KO HAMEHSA KE LIYE BURIED KERO FIAXTION SE."

Cause: 17 packages were missing in Claude's workspace, because the lock file points at a private cache that this workspace may not reach. The same versions are on the official npm registry and pass the same hashes.

The law:
1. docs/cursor-work/server/full-site-build.sh builds the whole awam website with the server's own command (bun run build:bun) from the exact staged files, starts the built server and asks for the front page.
2. Only that script writes docs/claude/state/FULL-SITE-BUILD-RECEIPT.txt, with the hash of the build files.
3. rules-gate.py FULL SITE BUILD (in GATE FOREVER) refuses a commit that changes a build file (src, public, scripts, web-wasm, package.json, bun.lock, vite.config.ts, tsconfig.json) without a receipt for exactly those files.
4. Not covered: the Rust engine has its own build and tests in the install line, and his server can still differ in what is installed on it; the install line keeps the old files when a build fails.
