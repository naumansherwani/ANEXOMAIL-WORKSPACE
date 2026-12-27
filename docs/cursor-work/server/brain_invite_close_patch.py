#!/usr/bin/env python3
# 27 Dec 2026 loophole (his 22:07 word "AUTOFIX KERO"): the LIVE old server has its own copy of the code. Its door POST /api/workspace/invitations
# let any member of a company invite people (no owner or admin check, no seat rule, no daily cap). This closes it (410) in the live
# routes/workspace.ts, and, where the live routes/org.ts has the policy preview, makes it read only the caller's own company.
# Prints: same | patched (and one line about org.ts). Exit 3 = the invite door was not found, nothing is written.
import re, sys
ws_in, org_in, ws_out, org_out = sys.argv[1:5]
w = open(ws_in, encoding="utf-8").read()
ORG_OLD = '.from("org_policies").select("*").eq("id", policy_id).limit(1)'
ORG_NEW = '.from("org_policies").select("*").eq("id", policy_id).eq("org_id", c.org_id).limit(1)'
try:
    o = open(org_in, encoding="utf-8").read()
except OSError:
    o = None
done_w = "BUN_INVITE_CLOSED" in w
door = re.compile(r'^(\w+)\.post\(\s*["\']/invitations["\'][^\n]*\{[ \t]*\r?\n', re.M)
found = list(door.finditer(w))
if not done_w and len(found) != 1:
    print("markers missing: invite door %d" % len(found)); sys.exit(3)
org_patch = o is not None and o.count(ORG_OLD) == 1
if done_w and not org_patch:
    print("same"); sys.exit(0)
if not done_w:
    m = found[0]
    head = "// 27 Dec 2026: the old invite door is CLOSED (no role check, no seat rule); invitations go only through the engine.\nconst BUN_INVITE_CLOSED = true;\n"
    body = '  if (BUN_INVITE_CLOSED) return res.status(410).json({ error: "moved_to_rust" });\n'
    w = w[:m.start()] + head + w[m.start():m.end()] + body + w[m.end():]
open(ws_out, "w", encoding="utf-8").write(w)
if o is not None:
    open(org_out, "w", encoding="utf-8").write(o.replace(ORG_OLD, ORG_NEW) if org_patch else o)
print("patched")
print("org preview: " + ("fixed" if org_patch else "not in the live file or already fixed"), file=sys.stderr)
