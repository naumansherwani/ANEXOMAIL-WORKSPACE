#!/usr/bin/env python3
"""ANEXOMAIL awam Rust engine: faster release build, SAME behaviour (his 10 Dec 2026 20:58 PKT word: FIX THE COMPILE TIME).

Usage: python3 -I cargo_fast_profile.py <path to a Cargo.toml copy>

Why: the live [profile.release] had opt-level = "z" (smallest size), lto = true (fat link-time optimisation of the whole engine in one
piece) and codegen-units = 1 (no parallel compile). That made one build of the engine take about 257 seconds on his server.
What it sets (only inside [profile.release], every other key such as strip stays word for word):
    opt-level = 2        (speed, not smallest size)
    lto = "thin"         (still optimises across crates, but in parallel)
    codegen-units = 16   (the compiler can use every core)
Idempotent: a second run changes nothing. Exit 0 = file is in the wanted state, 4 = could not parse, nothing written.
The caller (rust-engine-install.sh) runs this on a COPY, backs the real Cargo.toml up, and rolls it back with the binary if the build or
the /rpc/health check fails. The first build after this change recompiles every dependency once (the profile changed), later builds do not.
"""
import re
import sys

# 28 Dec 2026 (his word "WEB INTALLL BHUT TIME LETA HAI YEH BHI FIX KERO"): incremental = true keeps the compiled pieces of the
# engine between installs, so a change to a few files rebuilds only those pieces; LTO across crates cannot run incrementally, so
# lto = false (the per-crate local optimisation stays on). Same code, same behaviour; only the build reuses its earlier work.
WANT = [("opt-level", "2"), ("lto", "false"), ("codegen-units", "16"), ("incremental", "true")]


def main(path):
    try:
        s = open(path, encoding="utf-8").read()
    except OSError as e:
        print("cargo_fast_profile: cannot read %s: %s" % (path, e))
        return 4
    m = re.search(r"(?m)^\[profile\.release\][ \t]*\r?\n", s)
    if not m:
        s = s.rstrip("\n") + "\n\n[profile.release]\n" + "".join("%s = %s\n" % kv for kv in WANT)
        open(path, "w", encoding="utf-8").write(s)
        print("cargo_fast_profile: [profile.release] was missing, added")
        return 0
    start = m.end()
    nxt = re.search(r"(?m)^\[", s[start:])
    end = start + nxt.start() if nxt else len(s)
    body = s[start:end]
    changed = False
    for key, val in WANT:
        pat = re.compile(r"(?m)^[ \t]*%s[ \t]*=[ \t]*[^\r\n#]*(#[^\r\n]*)?$" % re.escape(key))
        line = "%s = %s" % (key, val)
        if pat.search(body):
            new = pat.sub(line, body, count=1)
        else:
            new = body.rstrip("\n") + "\n" + line + "\n"
        if new != body:
            body = new
            changed = True
    if changed:
        s = s[:start] + body + s[end:]
        open(path, "w", encoding="utf-8").write(s)
        print("cargo_fast_profile: [profile.release] set to opt-level 2, local LTO, 16 codegen units, incremental")
    else:
        print("cargo_fast_profile: already fast, nothing to change")
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print("usage: cargo_fast_profile.py <Cargo.toml copy>")
        sys.exit(4)
    sys.exit(main(sys.argv[1]))
