# COPY SYSTEM LAW (his 1 Dec 2026 01:40 order: "codes copy kero ... copy wala system kero aur sirf admin desk ke saath mix nahi kero")
COPY SYSTEM: the founder file is generated from the Desk file, never written beside it.
- Tool: docs/cursor-work/server/carbon-copy.py. Founder file = apply(Desk file, patch table). Tables: docs/claude/carbon-copy/<layer>.json (each entry is one visible old -> new pair).
- Layers now: vault-pure, vault-doors, vault-screen (browser side). Rust core stays under vault-match.py (11 functions byte-identical). Next layers: heartbeat (FH).
- `carbon-copy.py check` is a commit gate (COPY SYSTEM): a hand-edited founder file, a Desk change that breaks a patch, or an import of Desk code in a founder file FAILS the commit.
- A Desk change outside the patched regions is carried over by `carbon-copy.py write`; a Desk change inside a patched region stops the commit until a person decides the founder adaptation (`init <layer>`).
- Isolation: the founder file never imports src/desk. The two sides stay separate files in separate folders; only the generator reads both.
- RULE 52 COMBO: S=yes M=N/A L=yes.
