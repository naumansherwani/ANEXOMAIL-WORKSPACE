#!/usr/bin/env python3
"""COPY SYSTEM (his 1 Dec 2026 01:40 order: 'codes copy kero ... copy wala system kero aur sirf admin desk ke saath mix nahi kero').
The founder file is NOT hand-written beside the Desk file: founder file = apply(Desk file, patch table). The patch table (docs/claude/carbon-copy/<layer>.json) is the ONLY place where the founder differs from the Desk,
every difference is a visible (old -> new) pair, and every old text must occur exactly once in the Desk file.
  carbon-copy.py check          founder file must equal the generated output (commit gate: COPY SYSTEM). Exit 1 = drift, or a patch no longer fits the Desk file.
  carbon-copy.py write          regenerate every founder file from the Desk file + table (the normal way to carry a Desk change over)
  carbon-copy.py init <layer>   (re)build the table from the two files as they are now (only for a deliberate founder-side adaptation; the diff shows in git)
Isolation: the generated founder file may not import anything from src/desk (DESK ISOLATION LAW); checked here too."""
import difflib, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
def _ts(d, f): return {"desk": [d], "founder": f, "renames": []}
AD = "docs/claude/anexomail-command-center/admin-desk/sql/"
FS = "docs/cursor-work/sql/"
# SQL rename table (his 1 Dec 02:05 order: "SQL EDIT KERO RENAME KERO AUR FOUNDER KE MUTABIQ LIKH DO"): Desk names -> founder names, applied in this order to the Desk text before the patch table.
SQL_RENAMES = [
    (r"desk\.fadm_key_", "public.fkey_"), (r"\bfadm_key_", "fkey_"), (r"desk\.fadm_address\b", "public.fkey_address"), (r"desk\.fadm_audit\(", "public.fkey_note("),
    (r"desk\.ledger_checkpoint_frozen", "public.fkey_frozen"), (r"desk\.merkle_", "public.fkey_merkle_"), (r"desk\.wkd_", "public.fkey_wkd_"), (r"desk\.keylog_", "public.fkeylog_"),
    (r"desk\.openpgp_scan", "public.fkey_openpgp_scan"), (r"desk\.key_", "public.fkey_"), (r"desk\.(?=[a-z_]+\()", "public."), (r"\bdesk_app\b", "service_role"),
    (r"pg_catalog, desk\b", "pg_catalog, public"), (r"admindesk\.anexomail\.com/keylog", "founderworkspace.anexomail.com/keylog"),
    (r"desk\.fadm_vault_", "public.fkey_vault_"), (r"\bfadm_vault_publish", "fkey_vault_publish"), (r"desk\.%I", "public.%I"), (r"schemaname = 'desk'", "schemaname = 'public'"),
    (r"public\.fadm_ledger_verify\(\)", "(public.founder_audit_verify() IS NULL)"), (r"desk\.fadm_ledger WHERE kind =", "public.founder_audit WHERE action ="), (r"detail::text", "meta::text"), (r"desk-sql-install\.sh", "sql-run.sh"), (r"Desk app role", "founder service role"), (r"\bDesk\b", "founder"),
]
KERNEL = "docs/claude/anexomail-command-center/admin-desk/kernel/src/"
KERNEL_RENAMES = [
    (r"ANEXOMAIL ADMIN DESK KERNEL keylog\.rs", "ANEXOMAIL FOUNDER KERNEL keylog.rs"), (r"admindesk\.anexomail\.com/keylog", "founderworkspace.anexomail.com/keylog"), (r"anexo-desk-keylog-v1", "anexo-founder-keylog-v1"),
    (r"desk\.key_origin\(\)", "public.fkey_origin()"), (r"desk\.key_pq_context\(\)", "public.fkey_pq_context()"), (r"desk\.key_head_body\(\)", "public.fkey_head_body()"), (r"sql/AD35\.sql", "sql/E204"), (r"\bAD4[5-7]\b", "E204"), (r"DESK_KEYLOG_", "FOUNDER_KEYLOG_"),
    (r"/desk/v1/", "/founder/v1/"), (r"\bthe Desk\b", "the founder"), (r"\bDesk\b", "founder"),
]
SERVER = "docs/claude/anexomail-command-center/admin-desk/server/src/"
SERVER_PQ_RENAMES = [
    (r"Desk-own, never the founder key or crate \(DESK ISOLATION LAW\)", "founder-own, its own seed file, never the session or device key"),
    (r"ANEXOMAIL ADMIN DESK pq\.rs", "ANEXOMAIL FOUNDER keylog_pq.rs"), (r"anexo-desk-keylog-v1", "anexo-founder-keylog-v1"), (r"desk\.key_pq_context\(\)", "public.fkey_pq_context()"), (r"\(AD47\)|SQL AD47", "E204"),
    (r"kernel/src/keylog\.rs", "web-wasm/src/keylog.rs"), (r"/desk/v1/key\b", "/founder/v1/keys/state"), (r"/etc/anexomail-desk/pq\.seed", "/etc/anexomail/founder-keylog-pq.seed"), (r"DESK_MLDSA_SEED", "FOUNDER_MLDSA_SEED"),
    (r"crate::sign::unhex\(s\.trim\(\)\)\.filter", "hex::decode(s.trim()).ok().filter"), (r"crate::sign::hex\(&self\.pk\)", "hex::encode(&self.pk)"),
    (r"crate::sign::sha256_hex\(&self\.pk\)\[\.\.16\]\.to_string\(\)", "hex::encode(Sha256::digest(&self.pk))[..16].to_string()"), (r"crate::sign::sha256_hex\(s\.public_bytes\(\)\)\[\.\.16\]", "hex::encode(Sha256::digest(s.public_bytes()))[..16]"),
    (r"eprintln!\(\"desk:", "eprintln!(\"founder:"), (r"\bDesk-own\b", "founder-own"), (r"\bthe Desk\b", "the founder"), (r"\bDesk\b", "founder"), (r"desk\.key_", "public.fkey_"),
]
SERVER_SIG_RENAMES = [
    (r"ANEXOMAIL ADMIN DESK http_sig\.rs", "ANEXOMAIL FOUNDER http_sig.rs"), (r"/desk/v1/", "/founder/v1/"), (r"anexo-desk-browser", "anexo-founder-browser"), (r"anexo-desk-v1", "anexo-founder-v1"),
    (r'LABEL: &str = "desk"', 'LABEL: &str = "founder"'), (r"\bdesk=", "founder="), (r"x-desk-nonce", "x-fo-nonce"), (r"x-desk-mac", "x-fo-sig"), (r"\bthe Desk\b", "the founder"), (r"\bDesk\b", "founder"),
]
UI = "founder-web/src/desk/"
UI_RENAMES = [(r"DeskKeyLog", "FounderKeyLog"), (r"desk_keylog_pure", "keylog_pure"), (r"ADMIN DESK key directory screen", "FOUNDER key directory screen"), (r"ADMIN DESK company keys", "FOUNDER company keys"),
    (r"This is for the owner of the Desk\.", "This is for the founder."), (r"\bthe Desk's\b", "the founder's"), (r"\bthe Desk\b", "the founder"), (r"\bDesk\b", "founder"),
    # his 26 Dec 2026 11:50 word: the Hub speaks of the Resolution Hub; the founder copy still speaks of the founder (never mixed)
    (r"\bthe Resolution Hub's\b", "the founder's"), (r"\bthe Resolution Hub\b", "the founder"), (r"\bResolution Hub\b", "founder")]
LAYERS = {  # layer -> {desk: [file or (file, first line, last line)], founder: file, renames: [(regex, replacement)]}
    "vault-pure": _ts("founder-web/src/desk/desk_vault_pure.ts", "founder-web/src/vault/vault_pure.ts"),
    "vault-doors": _ts("founder-web/src/desk/desk_vault.ts", "founder-web/src/vault/vault_api.ts"),
    "vault-screen": _ts("founder-web/src/desk/DeskVault.tsx", "founder-web/src/vault/FounderVault.tsx"),
    "sql-keylog": {"desk": [(AD + "AD35.sql", 427, 522), AD + "AD45.sql", AD + "AD46.sql", AD + "AD47.sql"], "founder": FS + "E204_founder_key_log.sql", "renames": SQL_RENAMES + [(r"\bAD4[5-7]\b", "E204")]},
    "sql-keylog-guard": {"desk": [AD + "AD48.sql"], "founder": FS + "E205_founder_key_log_guard.sql", "renames": SQL_RENAMES + [(r"\bAD48\b", "E205")]},
    "sql-keylog-publish": {"desk": [AD + "AD51.sql"], "founder": FS + "E206_founder_key_publish.sql", "renames": SQL_RENAMES + [(r"\bAD51\b", "E206")]},
    "sql-check-keylog": {"desk": [AD + "checks/AD45-check.sql", AD + "checks/AD46-check.sql", AD + "checks/AD47-check.sql"], "founder": FS + "CHECK_E204.sql", "renames": SQL_RENAMES + [(r"\bAD4[5-7]\b", "E204")]},
    "sql-check-guard": {"desk": [AD + "checks/AD48-check.sql"], "founder": FS + "CHECK_E205.sql", "renames": SQL_RENAMES + [(r"\bAD48\b", "E205")]},
    "kernel-keylog": {"desk": [KERNEL + "keylog.rs"], "founder": "web-wasm/src/keylog.rs", "renames": KERNEL_RENAMES},
    "server-httpsig": {"desk": [SERVER + "http_sig.rs"], "founder": "server/founder/src/http_sig.rs", "renames": SERVER_SIG_RENAMES},
    "server-pq": {"desk": [SERVER + "pq.rs"], "founder": "server/founder/src/keylog_pq.rs", "renames": SERVER_PQ_RENAMES},
    "ui-keylog-pure": {"desk": [UI + "desk_keylog_pure.ts"], "founder": "founder-web/src/vault/keylog_pure.ts", "renames": UI_RENAMES},
    "ui-keylog-test": {"desk": [UI + "desk_keylog_pure.test.ts"], "founder": "founder-web/src/vault/keylog_pure.test.ts", "renames": UI_RENAMES},
    "ui-keylog-screen": {"desk": [UI + "DeskKeyLog.tsx"], "founder": "founder-web/src/vault/FounderKeyLog.tsx", "renames": UI_RENAMES},
    "sql-check-publish": {"desk": [AD + "checks/AD51-check.sql"], "founder": FS + "CHECK_E206.sql", "renames": SQL_RENAMES + [(r"\bAD51\b", "E206")]},
}
TAB = R + "/docs/claude/carbon-copy/"
def rd(p): return open(R + "/" + p, encoding="utf-8").read()
def desk_text(spec):
    parts = []
    for src in spec["desk"]:
        if isinstance(src, tuple): parts.append("\n".join(rd(src[0]).split("\n")[src[1] - 1:src[2]]))
        else: parts.append(rd(src))
    t = "\n".join(parts)
    for rx, rep in spec["renames"]: t = re.sub(rx, rep, t)
    return t
def build(desk, founder):
    a, b = desk.split("\n"), founder.split("\n"); raw = difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes(); codes = []
    for c in raw:  # changes separated by a short equal block are ONE change (so no two patches ever overlap)
        codes.append(c)
        while len(codes) >= 3 and codes[-1][0] != "equal" and codes[-2][0] == "equal" and codes[-3][0] != "equal" and codes[-2][2] - codes[-2][1] <= 4:
            z, e, y = codes.pop(), codes.pop(), codes.pop(); codes.append(("replace", y[1], z[2], y[3], z[4]))
    ops = []
    for n, (tag, i1, i2, j1, j2) in enumerate(codes):
        if tag == "equal": continue
        lo_lim = codes[n - 1][1] if n and codes[n - 1][0] == "equal" else i1   # equal lines before this change (never another change)
        hi_lim = codes[n + 1][2] if n + 1 < len(codes) and codes[n + 1][0] == "equal" else i2
        lo, hi = (i1 - 1 if i1 == i2 and i1 > 0 else i1), i2   # a pure insert needs one anchor line
        while True:
            old = "\n".join(a[lo:hi])
            if old and desk.count(old) == 1 and (j2 > j1 or lo < i1 or hi > i2): break   # a pure deletion keeps one context line, so the newlines stay right
            if lo > lo_lim: lo -= 1
            elif hi < hi_lim: hi += 1
            else: sys.exit("cannot anchor a change uniquely near Desk line %d" % (i1 + 1))
        ops.append({"old": old, "new": "\n".join(a[lo:i1] + b[j1:j2] + a[i2:hi])})
    return ops
def apply(desk, ops):
    spans = []
    for n, o in enumerate(ops, 1):
        if desk.count(o["old"]) != 1: return None, "patch %d does not fit the Desk file exactly once: %r" % (n, o["old"][:70])
        i = desk.index(o["old"]); spans.append((i, i + len(o["old"]), o["new"]))
    spans.sort()
    for x, y in zip(spans, spans[1:]):
        if x[1] > y[0]: return None, "two patches overlap near %r" % desk[y[0]:y[0] + 50]
    t = desk
    for i, j, new in reversed(spans): t = t[:i] + new + t[j:]
    return t, None
def table(layer):
    with open(TAB + layer + ".json", encoding="utf-8") as f: return json.load(f)["ops"]
def isolation(layer, text):
    bad = re.findall(r"""from\s+["'][^"']*/desk/[^"']*["']|from\s+["']\.\./desk/""", text)
    return ["%s imports Desk code: %s" % (layer, bad[0])] if bad else []
def main(mode, layer=None):
    errs = []
    for name, spec in LAYERS.items():
        fp = spec["founder"]
        if mode == "init" and name != layer: continue
        if mode in ("check", "write") and not os.path.exists(TAB + name + ".json"): continue   # a layer joins the gate when its table exists
        desk = desk_text(spec)
        if mode == "init":
            os.makedirs(TAB, exist_ok=True)
            json.dump({"layer": name, "desk": [str(x) for x in spec["desk"]], "founder": fp, "ops": build(desk, rd(fp))}, open(TAB + name + ".json", "w", encoding="utf-8"), indent=1, ensure_ascii=False); print("table written", name); continue
        try: out, err = apply(desk, table(name))
        except OSError: errs.append(name + ": patch table missing"); continue
        if err: errs.append(name + ": " + err); continue
        errs += isolation(name, out)
        if mode == "write": open(R + "/" + fp, "w", encoding="utf-8").write(out)
        elif out != rd(fp): errs.append(name + ": founder file differs from Desk file + patch table (hand-edited, or the Desk changed): run carbon-copy.py write")
    if errs: print("COPY SYSTEM FAIL: " + "; ".join(errs)); sys.exit(1)
    if mode == "base":
        pass
    elif mode != "init":
        live = [n for n in LAYERS if os.path.exists(TAB + n + ".json")]; print("COPY SYSTEM OK: %d founder files = Desk file + patch table (%s)" % (len(live), ", ".join(live)))
if __name__ == "__main__":
    m = sys.argv[1] if len(sys.argv) > 1 else "check"
    if m == "base" and len(sys.argv) > 2: sys.stdout.write(desk_text(LAYERS[sys.argv[2]])); sys.exit(0)   # base <layer>: the renamed Desk text (the starting point of a new founder file)
    if m not in ("check", "write", "init") or (m == "init" and len(sys.argv) < 3): sys.exit(__doc__)
    main(m, sys.argv[2] if len(sys.argv) > 2 else None)
