#!/usr/bin/env python3
"""Cargo.toml mein migration worker ke liye sirf 2 crate judta hai (founder ne G30 ke liye ijazat di, 19 Oct 2026):

    rustls        = { version = "0.23", default-features = false, features = ["ring", "std", "tls12"] }
    webpki-roots  = "0.26"

Kya karta hai:
  * sirf `[dependencies]` section mein, uske aakhri item ke baad, ek line per crate jodta hai;
  * jo crate pehle se likha ho use nahi chhedta (idempotent: dobara chalane par kuch nahi badalta);
  * kuch bhi samajh na aaye (section nahi mila, file khali) => kuch likhe baghair exit 4.
Baqi Cargo.toml (version, features, profile.release) jaisa hai waisa rehta hai.

usage: python3 -I cargo_migration_deps.py <Cargo.toml>
"""
import re
import sys

NEED_EMOJI = [   # QC1e D4A (awam only, his word 20 Nov 2026 03:2x: "2 crate jodo"): pure Rust, no unsafe, no C
    ("image-webp", 'image-webp = "0.2"'),
    ("png", 'png = "0.18"'),
]
NEED_ANSIGN = [   # P4 AW-R52-A (his word 11 Dec 2026, Rule 52 hybrid): signing of the dashboard answers, pure Rust, no C
    ("ed25519-dalek", 'ed25519-dalek = { version = "2", default-features = false }'),
    ("fips204", 'fips204 = { version = "0.5", default-features = false, features = ["ml-dsa-65", "default-rng"] }'),
]
NEED_PQCSIG = [   # AW-PQC N3 (his 22 Dec 2026 word): the key's own post-quantum signatures are checked in the engine, pure Rust, no C
    ("fips204", 'fips204 = { version = "0.5", default-features = false, features = ["ml-dsa-65", "ml-dsa-87", "default-rng"] }'),
    ("ed25519-dalek", 'ed25519-dalek = { version = "2", default-features = false }'),
    ("sha3", 'sha3 = "0.10"'),
    ("ed448-goldilocks-plus", 'ed448-goldilocks-plus = "0.16"'),
]
NEED_PQCLOCK = [   # AW-PQC N4 (his 22 Dec 2026 word): mail locked with the recipient's post-quantum key (RFC 9980), pure Rust, no C
    ("fips203", 'fips203 = { version = "0.4", default-features = false, features = ["ml-kem-768", "ml-kem-1024", "default-rng"] }'),
    ("x25519-dalek", 'x25519-dalek = { version = "2", features = ["static_secrets"] }'),
    ("x448", 'x448 = "0.6"'),
    ("aes", 'aes = "0.8"'),
    ("aes-kw", 'aes-kw = "0.2"'),
    ("ocb3", 'ocb3 = "0.1"'),
    ("hkdf", 'hkdf = "0.12"'),
    ("sha3", 'sha3 = "0.10"'),
    ("getrandom", 'getrandom = "0.2"'),
]
NEED_PGDIRECT = [   # K11.1 LV-14 V14-11 (his 26 Dec 2026 06:29 word): the key copy engine's own direct PostgreSQL road, TLS 1.3, pure Rust, no C
    ("rustls", 'rustls = { version = "0.23", default-features = false, features = ["ring", "std", "tls12"] }'),
    ("tokio-postgres", 'tokio-postgres = { version = "0.7", default-features = false, features = ["runtime"] }'),
    ("tokio-postgres-rustls", 'tokio-postgres-rustls = "0.13"'),
    ("rustls-pemfile", 'rustls-pemfile = "2"'),
    # X25519MLKEM768 for the database road too (ring has no ML-KEM; only the key exchange group comes from aws-lc-rs, the founder way of K8c)
    ("rustls-post-quantum", 'rustls-post-quantum = "0.2"'),
]
NEED = [
    ("rustls", 'rustls = { version = "0.23", default-features = false, features = ["ring", "std", "tls12"] }'),
    ("webpki-roots", 'webpki-roots = "0.26"'),
]


def patch(text, need=None):
    """returns (new_text, added_names, present_names) or raises ValueError."""
    m = re.search(r"^\[dependencies\][ \t]*\r?$", text, re.M)
    if not m:
        raise ValueError("`[dependencies]` section nahi mila")
    nxt = re.search(r"^\[", text[m.end():], re.M)
    end = m.end() + nxt.start() if nxt else len(text)
    body = text[m.end():end]
    if not body.strip():
        raise ValueError("`[dependencies]` khali hai — ajeeb, kuch nahi badla")
    added, present, lines = [], [], []
    for name, line in (need or NEED):
        if re.search(r"^[ \t]*" + re.escape(name) + r"[ \t]*=", body, re.M):
            present.append(name)
        else:
            added.append(name)
            lines.append(line)
    if not lines:
        return text, added, present
    stripped = body.rstrip()
    tail = body[len(stripped):]  # blank lines before the next section (or the final newline)
    if not tail:
        tail = "\n"
    new_body = stripped + "\n" + "\n".join(lines) + tail
    return text[: m.end()] + new_body + text[end:], added, present


def add_ml_dsa_87(text):
    """An engine that already signs has fips204 with ML-DSA-65 only: add the ML-DSA-87 feature to that one line (idempotent)."""
    m = re.search(r"^[ \t]*fips204[ \t]*=.*$", text, re.M)
    if not m or '"ml-dsa-87"' in m.group(0):
        return text
    if '"ml-dsa-65"' not in m.group(0):
        raise ValueError("fips204 ki line mein features samajh nahi aaye")
    return text[: m.start()] + m.group(0).replace('"ml-dsa-65"', '"ml-dsa-65", "ml-dsa-87"') + text[m.end():]


def main(argv):
    if len(argv) not in (2, 3):
        print("usage: cargo_migration_deps.py <Cargo.toml>")
        return 2
    path = argv[1]
    try:
        text = open(path, encoding="utf-8").read()
    except OSError as e:
        print("Cargo.toml padh nahi saka: %s" % e)
        return 4
    try:
        kind = argv[2] if len(argv) > 2 else ''
        new, added, present = patch(text, {'emoji': NEED_EMOJI, 'ansign': NEED_ANSIGN, 'pqcsig': NEED_PQCSIG, 'pqclock': NEED_PQCLOCK, 'pgdirect': NEED_PGDIRECT}.get(kind))
        if kind == 'pqcsig':
            wider = add_ml_dsa_87(new)
            if wider != new:
                new, added = wider, added + ["fips204 ml-dsa-87"]
    except ValueError as e:
        print("PATCH FAIL: %s" % e)
        return 4
    if present:
        print("   Cargo.toml: pehle se hai -> %s" % ", ".join(present))
        mm = re.search(r"^[ \t]*rustls[ \t]*=.*$", text, re.M)
        if mm and '"ring"' not in mm.group(0):
            print("   (dhyan: rustls ki maujooda line mein \"ring\" feature nahi — build fail ho sakta hai; fail hua to sab wapas ho jata hai)")
    if added:
        with open(path, "w", encoding="utf-8") as f:
            f.write(new)
        print("   Cargo.toml: judne wale crate -> %s" % ", ".join(added))
    else:
        print("   Cargo.toml: kuch judna nahi hai")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
