#!/usr/bin/env bash
# CONTROL PLANE LOGIN REFRESH (his 9 Dec 2026 00:39 PKT order, part of the SQL install). awam-sql.sh sets a NEW password for the read-only database login cp_lookup (and cp_customer_door) on every SQL install and stores the new URL root-only in db.url / db-customer.url.
# The running Control Plane keeps a COPY of those URLs in cp.env, so right after a SQL install it still held the OLD password and answered "database unavailable (db error)" until the web install rewrote cp.env.
# This script copies the fresh URLs into cp.env (only the two URL lines, atomically, mode 600, never printed) and restarts the unit, so the Control Plane never runs on a stale password. Nothing is built, nothing else in cp.env changes; without cp.env or the unit it does nothing (the web install writes cp.env itself).
set -uo pipefail
ETC="${CPETC:-/etc/anexomail-controlplane}"; SVC="${CPSVC:-anexomail-controlplane}"; CTL="${SYSCTL:-systemctl}"
echo "== CONTROL PLANE LOGIN REFRESH (SQL install rotated the read-only password)"
[ -s "$ETC/cp.env" ] || { echo "   Control Plane not installed yet (no cp.env): nothing to refresh, the web install writes it"; exit 0; }
[ -s "$ETC/db.url" ] || { echo "   WARN: no db.url: the SQL step did not store a login, cp.env left as it is"; exit 0; }
python3 -I - "$ETC" <<'PY' || { echo "   WARN: cp.env refresh failed; cp.env left as it was (the web install rewrites it)"; exit 0; }
import os, sys, tempfile
etc = sys.argv[1]
def read(name):
    p = os.path.join(etc, name)
    return open(p, encoding="utf-8").read().strip() if os.path.isfile(p) and os.path.getsize(p) > 0 else ""
fresh = {"CP_DB_URL": read("db.url"), "CP_CUSTOMER_DB_URL": read("db-customer.url")}
env = os.path.join(etc, "cp.env")
lines = open(env, encoding="utf-8").read().split("\n")
out, changed = [], 0
for ln in lines:
    key = ln.split("=", 1)[0]
    if key in fresh and fresh[key] and ln != key + "=" + fresh[key]:
        ln = key + "=" + fresh[key]; changed += 1
    out.append(ln)
if changed:
    fd, tmp = tempfile.mkstemp(dir=etc, prefix=".cp.env.")
    os.fchmod(fd, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.write("\n".join(out))
    os.replace(tmp, env)
print("   cp.env: %d login line(s) refreshed (passwords never printed)" % changed)
sys.exit(0)
PY
if "$CTL" cat "$SVC.service" >/dev/null 2>&1; then
  "$CTL" restart "$SVC" >/dev/null 2>&1 || echo "   WARN: restart of $SVC failed; run the web install to repair it"
  sleep 2
  if [ "$("$CTL" is-active "$SVC" 2>/dev/null)" = active ]; then echo "   OK: Control Plane restarted, running on the fresh read-only login"; else echo "   WARN: Control Plane is not active after the restart (run the web install, it rebuilds and proves it)"; fi
else
  echo "   no Control Plane unit yet: nothing to restart"
fi
exit 0
