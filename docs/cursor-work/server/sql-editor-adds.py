#!/usr/bin/env python3
"""What the Supabase SQL editor adds to a file by itself (seen on the founder's screen 31 Dec 2026 19:45; supabase/supabase issue 55861 and pull request 55863).
The editor reads the statements as text, finds CREATE TABLE, and for a table without a readable ENABLE ROW LEVEL SECURITY it offers "Run and enable RLS" and
appends one ALTER TABLE for each at the END. By then the install switch of our file is off, so the guard of the file refuses the added line and the whole run is taken back.
Older editors read only one line, so our own line must stand on ONE line. Prints the lines the editor would add; nothing printed = the file is safe there.
Text inside a dollar quote does not count: neither a table made there nor a rule given there."""
import re, sys
s = re.sub(r"--[^\n]*", "", open(sys.argv[1], encoding="utf-8").read())
s = re.sub(r"(\$[A-Za-z0-9_]*\$).*?\1", "''", s, flags=re.S)
name = lambda x: x.replace('"', "").lower().split(".")[-1]
made = re.findall(r"create\s+table\s+(?:if\s+not\s+exists\s+)?([\w\".]+)", s, re.I)
walled = {name(x) for x in re.findall(r"alter\s+table\s+(?:if\s+exists\s+)?(?:only\s+)?([\w\".]+)[^\n]*?enable\s+row\s+level\s+security", s, re.I)}
for t in dict.fromkeys(made):
    if name(t) not in walled:
        print(f"alter table {t} enable row level security;")
