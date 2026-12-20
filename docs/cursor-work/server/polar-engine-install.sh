#!/usr/bin/env bash
# ANEXOMAIL: install the Polar engine (pm2 polar-rust-payment) from origin/main WITHOUT a git pull.
# Why: /opt/anexomail-web is kept by fetch + "git show" (pull.sh, sql-run.sh), so its working tree is
# never merged and "git pull" stops with "local changes would be overwritten" (20 Dec 2026). This script
# takes the engine folder straight out of origin/main into a temporary folder and runs the engine's own
# deploy.sh from there (backup of every changed file, cargo build, pm2 restart, health lines).
# It changes nothing in /opt/anexomail-web and never touches the engine .env.
set -euo pipefail
WEB="${WEB_DIR:-/opt/anexomail-web}"
git -C "$WEB" fetch -q origin main
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
git -C "$WEB" archive origin/main server/rust/polar-payment | tar -x -C "$T"
echo "==> engine source: origin/main $(git -C "$WEB" rev-parse --short origin/main)"
bash "$T/server/rust/polar-payment/deploy.sh"
