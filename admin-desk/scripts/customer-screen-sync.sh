#!/usr/bin/env bash
# The customer screen (Z4c-3) has ONE canonical source inside the Admin Desk folder (customer-screen/app.consent.tsx, where the gates look for it) and ONE deployed copy as the single new awam route file src/routes/app.consent.tsx. Run from the repo root; the two must be byte-equal (cm.sh runs this before every commit).
set -eu
cd "$(dirname "$0")/../../../../.."
cp docs/claude/anexomail-command-center/admin-desk/customer-screen/app.consent.tsx src/routes/app.consent.tsx && echo "customer screen synced: src/routes/app.consent.tsx = admin-desk/customer-screen/app.consent.tsx"
