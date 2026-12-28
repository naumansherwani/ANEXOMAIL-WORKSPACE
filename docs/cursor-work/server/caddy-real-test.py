#!/usr/bin/env python3
"""CADDY REAL VALIDATE (his 27 Dec 2026 03:10 order: "LOOPHOLE TUMSE TALASH KERWAYE COMMIT SE PEHLE ... HARD GATES KO").

Why it exists: caddy-awam-top.sh was committed after tests with a FAKE caddy that always said "valid"; on his server the real
Caddy v2.11.4 refused the new config (a global key_type and cert_issuer conflict with the on_demand catch-all site). The safety
net held (nothing changed), but the loophole was the test itself. From now a script that writes his Caddyfile is committed only
after it ran against the REAL Caddy binary of his version on the repo samples in docs/cursor-work/server/caddy-samples/.

Use (in the sandbox, never on his server):
    CADDY_BIN=/path/to/caddy python3 docs/cursor-work/server/caddy-real-test.py docs/cursor-work/server/<script>.sh
For every sample: plan must exit 0 and leave the file unchanged; MODE=apply must exit 0 and leave a file the real Caddy accepts;
a second apply must change nothing. systemctl and curl are stand-ins (no network, no service); caddy is the real binary.
On success the receipt docs/claude/state/CADDY-REAL-VALIDATE.json records the script's SHA-256, the Caddy version and the samples;
rules-gate.py CADDY REAL VALIDATE refuses a staged Caddyfile-writing script whose SHA-256 is not in the receipt.
"""
import hashlib, json, os, pathlib, shutil, subprocess, sys, tempfile, time

ROOT = pathlib.Path(__file__).resolve().parents[3]
SAMPLES = ROOT / "docs/cursor-work/server/caddy-samples"
RECEIPT = ROOT / "docs/claude/state/CADDY-REAL-VALIDATE.json"
HIS_VERSION = "v2.11.4"

FAKE_CURL = """#!/bin/bash
code=200; for a in "$@"; do case "$a" in *anexomail.com/api/consent/*) code=410;; *anexomail.com/rpc/consent.*) code=401;; esac; done
for a in "$@"; do case "$a" in *%{http_code}*) echo -n $code; exit 0;; esac; done
printf 'HTTP/2 200\\r\\nstrict-transport-security: x\\r\\nx-content-type-options: nosniff\\r\\nreferrer-policy: x\\r\\ncross-origin-opener-policy: x\\r\\npermissions-policy: x\\r\\ncontent-security-policy: x\\r\\n\\r\\n'
"""


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__); return 2
    script = (ROOT / sys.argv[1]).resolve() if not os.path.isabs(sys.argv[1]) else pathlib.Path(sys.argv[1])
    caddy = os.environ.get("CADDY_BIN", "")
    if not caddy or not os.access(caddy, os.X_OK):
        print("FAIL: CADDY_BIN must point at the real Caddy binary"); return 2
    ver = subprocess.run([caddy, "version"], capture_output=True, text=True).stdout.strip()
    if not ver.startswith(HIS_VERSION):
        print("FAIL: Caddy %s is not his version %s" % (ver, HIS_VERSION)); return 2
    samples = sorted(SAMPLES.glob("*.Caddyfile"))
    if not samples:
        print("FAIL: no samples in %s" % SAMPLES); return 2
    ok_all = True
    with tempfile.TemporaryDirectory() as td:
        tdp = pathlib.Path(td); b = tdp / "bin"; b.mkdir()
        shutil.copy(caddy, b / "caddy")
        (b / "systemctl").write_text("#!/bin/bash\nexit 0\n"); (b / "curl").write_text(FAKE_CURL)
        for f in b.iterdir(): f.chmod(0o755)
        env = dict(os.environ, PATH="%s:%s" % (b, os.environ.get("PATH", "")))
        for s in samples:
            work = tdp / s.name; shutil.copy(s, work); before = work.read_bytes()
            env["CADDYFILE"] = str(work)
            def run(mode):
                e = dict(env); e.pop("MODE", None)
                if mode: e["MODE"] = mode
                return subprocess.run(["bash", str(script)], capture_output=True, text=True, env=e, timeout=180)
            p = run(None)
            plan_ok = p.returncode == 0 and work.read_bytes() == before
            a = run("apply")
            v = subprocess.run([caddy, "validate", "--config", str(work), "--adapter", "caddyfile"], capture_output=True, text=True)
            apply_ok = a.returncode == 0 and v.returncode == 0
            after = work.read_bytes()
            a2 = run("apply")
            again_ok = a2.returncode == 0 and work.read_bytes() == after
            ok = plan_ok and apply_ok and again_ok
            ok_all &= ok
            print("%s %s: plan %s, apply+real validate %s, second apply same %s" % (
                "OK  " if ok else "FAIL", s.name, plan_ok, apply_ok, again_ok))
            if not ok:
                for out in (p, a, a2):
                    tail = (out.stdout + out.stderr).strip().splitlines()[-4:]
                    for line in tail: print("     | " + line[:200])
    if not ok_all:
        print("FAIL: receipt not written"); return 1
    data = json.loads(RECEIPT.read_text()) if RECEIPT.exists() else {"law": "CADDY REAL VALIDATE (his 27 Dec 2026 03:10)", "scripts": {}}
    rel = str(script.relative_to(ROOT))
    data["scripts"][rel] = {
        "sha256": hashlib.sha256(script.read_bytes()).hexdigest(),
        "caddy": ver.split()[0],
        "samples": {s.name: hashlib.sha256(s.read_bytes()).hexdigest() for s in samples},
        "at": time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime()),
    }
    RECEIPT.write_text(json.dumps(data, indent=2) + "\n")
    print("RECEIPT: %s %s" % (rel, data["scripts"][rel]["sha256"][:12]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
