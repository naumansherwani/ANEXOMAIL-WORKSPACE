#!/usr/bin/env bash
# BL-R3A0-MIGRATE MIG-1 (SIDE: ADMIN DESK (RESOLUTION HUB), 5 Dec 2026): ONE place for the Hub host name in every Hub script.
# Source of truth on the server = the Hub's OWN setting DESK_HOST (systemd environment of anexomail-desk, read by server/src/hostcfg.rs).
# Closed list, same as hostcfg.rs and desk_host_pure.ts; unset or unknown = today's live name. Read-only: prints nothing, changes nothing.
# Use in a script: . <(git -C "${REPO:-/opt/anexomail-web}" show origin/main:admin-desk/scripts/hub-host.sh); : "${HUBH:?hub-host.sh not loaded}"
HUB_NEW=commandcenteros.anexomail.com
HUB_DEFAULT=$HUB_NEW   # FR-8 (6 Dec 2026): the old name is ended for ever; the closed list holds ONE name
HUBH="$(systemctl show anexomail-desk -p Environment --value 2>/dev/null | tr ' ' '\n' | sed -n 's/^DESK_HOST=//p' | tail -1 | tr 'A-Z' 'a-z')"
case "$HUBH" in "$HUB_NEW") ;; *) HUBH="$HUB_DEFAULT" ;; esac
export HUBH HUB_DEFAULT HUB_NEW
