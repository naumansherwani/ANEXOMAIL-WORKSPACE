#!/usr/bin/env python3
"""TECH STACK LAW (his 22 Dec 2026 19:40 PKT word): the block TECH-STACK of the Rule 52 file is made from
docs/claude/TECH-STACK-REGISTRY.json. Rule A: a technology that web search brought into code is added to Rule 52 by
itself and the old one it replaces is moved to the retired list.
  tech-stack-sync.py sync   rewrite the block
  tech-stack-sync.py check  exit 1 when the block is not what the registry says (the gate calls this)
"""
import json, sys
REG = "docs/claude/TECH-STACK-REGISTRY.json"
R52 = "docs/claude/RULE-52-COMBO-LAW-24NOV.md"
BEGIN = "<!-- TECH-STACK:BEGIN (made by docs/cursor-work/server/tech-stack-sync.py from docs/claude/TECH-STACK-REGISTRY.json, never edited by hand) -->"
END = "<!-- TECH-STACK:END -->"


def block():
    r = json.load(open(REG))
    out = [BEGIN, "", "## LIVE TECHNOLOGY LIST (Rule A and Rule B, his 22 Dec 2026 19:40 PKT word)", "",
           "Every line is in code, in the footer stack, and where it has package lines in the package cards and the pricing table. The gate check TECH STACK REGISTRY refuses a commit otherwise.", ""]
    for t in r["technologies"]:
        if t.get("status") != "live":
            continue
        extra = []
        if t.get("rule52_entry"):
            extra.append("Rule 52 " + t["rule52_entry"] + " ENTRY")
        if t.get("replaces"):
            extra.append("replaces " + t["replaces"])
        if t.get("plans"):
            extra.append("packages: " + ", ".join(sorted(t["plans"])))
        out.append("- LIVE " + t["id"] + ": " + t["name"] + ("" if not extra else " (" + "; ".join(extra) + ")") + ". Code: " + ", ".join(sorted({c["file"] for c in t["code"]})))
    out += ["", "## RETIRED TECHNOLOGY TEXT (removed from every screen, never shown again)", ""]
    for x in r["retired"]:
        out.append("- RETIRED " + x["when"] + ": " + x["text"] + " -> " + x["replaced_by"] + " (" + x["why"] + ")")
    out += ["", END]
    return "\n".join(out)


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    s = open(R52, errors="ignore").read()
    want = block()
    if BEGIN in s and END in s:
        a = s.index(BEGIN)
        b = s.index(END) + len(END)
        have = s[a:b]
        new = s[:a] + want + s[b:]
    else:
        have = ""
        head, sep, rest = s.partition("\n")
        new = head + sep + "\n" + want + "\n" + rest
    if mode == "sync":
        if new != s:
            open(R52, "w").write(new)
            print("tech-stack-sync: block written")
        else:
            print("tech-stack-sync: already the same")
        return 0
    if have != want:
        print("tech-stack-sync: the TECH-STACK block of " + R52 + " is not what the registry says; run: python3 docs/cursor-work/server/tech-stack-sync.py sync")
        return 1
    print("tech-stack-sync: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
