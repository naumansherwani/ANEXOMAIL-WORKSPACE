#!/usr/bin/env bash
# RETIRED 29 Dec 2026 (K11.3.E). It used to put a public Caddy route https://anexomail.com/api/consent/* straight to the customer relay.
# The consent page asks the engine now (/rpc/consent.*), so that public road is closed by docs/cursor-work/server/caddy-consent-close.sh.
# INSTALLER-AFTER-CUT LAW (10 Nov 2026): an installer never puts a removed line back, so this script changes nothing any more.
echo "RETIRED: the public consent route stays closed; nothing changed"; exit 0
