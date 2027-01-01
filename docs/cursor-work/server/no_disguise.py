#!/usr/bin/env python3
"""NO DISGUISE (his 1 Jan 2027 06:14 word: "GATES KE SAATH DHOKHA NAHI KERO IS KA HARDEST HAAL NIKALO AUR WOH KERO").
On 1 Jan 2027 05:57 the writer of SQL E298 was refused by the gate for one line and wrote the same words in two glued pieces, so that the gate did not see them.
From now on every staged code file is read a second time with its glued pieces put together. A word the gate looks for that stands only in the joined text is a
disguise and no commit happens. The selftest carries that very line, so nobody can take the check out without a red gate.
  python3 no_disguise.py --selftest
"""
import re, sys
CODE = (".sql", ".rs", ".ts", ".tsx", ".js", ".mjs", ".cjs", ".py", ".sh")
# what the gate looks for, in code of every side
WORDS = [r"create (or replace )?function", r"function public\.\w+", r"create (or replace )?view", r"create (policy|trigger|role|event trigger)", r"revoke all", r"\bgrant \w+", r"\bto (anon|authenticated|public)\b",
         r"drop (table|function|trigger|policy|event trigger)", r"disable (trigger|row level)", r"alter (table|function|event trigger|default)", r"security definer", r"session_replication_role",
         r"pg_get_functiondef", r"pg_sleep", r"no-verify", r"web ?hook", r"web ?socket", r"chairman_footer_ok", r"lorem ipsum", r"planned-"]

def joined(t):
    """The text as the machine will read it: glued pieces together, letters given as numbers written out, empty remarks inside a word taken away."""
    t = re.sub(r"(?:pg_catalog\.)?\bchr\(\s*(\d{1,3})\s*\)", lambda m: "'" + (chr(int(m.group(1))) if 32 <= int(m.group(1)) < 127 and int(m.group(1)) != 39 else " ") + "'", t, flags=re.I)
    t = re.sub(r"\\x([2-7][0-9a-fA-F])", lambda m: chr(int(m.group(1), 16)), t)
    t = re.sub(r"/\*[^*]{0,40}\*/", " ", t)
    for _ in range(60):
        n = re.sub(r"(['\"`])[ \t\r\n]*(?:\|\||\+|,(?=\s*['\"`]\s*\)))[ \t\r\n]*[eE]?\1", "", t)            # 'a' || 'b'   "a" + "b"
        n = re.sub(r"(?<=[\w ])(['\"])[ \t]*\r?\n[ \t]*\1(?=[\w ])", "", n)                                   # 'a' <new line> 'b'
        n = re.sub(r"\bconcat\(\s*('(?:[^']|'')*)'\s*,\s*'", r"concat(\1", n, flags=re.I)
        if n == t: break
        t = n
    return re.sub(r"[ \t]+", " ", t)

def found(t, extra=()):
    a, b = re.sub(r"[ \t]+", " ", t).lower(), joined(t).lower(); out = []
    for w in list(WORDS) + [re.escape(x.lower()) for x in extra if x]:
        if len(re.findall(w, b)) > len(re.findall(w, a)):
            m = re.search(w, b) if not re.search(w, a) else None
            out.append(m.group(0) if m else w)
    return out

def selftest():
    bad = ["pg_temp.e298_no('create or replace function ' || 'public.first_way298(p_user uuid) returns jsonb')",   # the line of 1 Jan 2027 05:57
           "execute 'gr' || 'ant execute on function f() to an' || 'on';", "execute 'revoke a'\n  || 'll on x';", "x = \"web\" + \"socket\"", "execute concat('drop ta', 'ble x');",
           "execute 'dis' || chr(97) || 'ble trigger';", "execute 'alter/**/ ta' || 'ble x';"]
    good = ["execute 'alter table ' || t || ' enable row level security';", "select 'a' || 'b';", "grant execute on function f() to service_role;", "s = \"one\" + \"two\""]
    ok = all(found(x) for x in bad) and not any(found(x) for x in good)
    # the line of 1 Jan 2027 05:57: the name of the function stood behind the glue
    real = "pg_temp.e298_no('create or replace function ' || 'public.first_way298(p_user uuid) returns jsonb')"
    return ok and "create or replace function public." in joined(real) and "create or replace function public." not in real

if __name__ == "__main__":
    print("no_disguise selftest:", "OK" if selftest() else "FAIL"); sys.exit(0 if selftest() else 1)
