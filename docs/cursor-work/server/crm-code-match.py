#!/usr/bin/env python3
"""His 29 Dec 2026 10:02 word: "YEH LIST SE JODO MATCH KERO CODES HAI KE NAHI EK EK CODE HONA LAZMI HAI VERNA NO COMMIT GATES BOLAY GAY".
Reads his 29 rows (docs/claude/state/CRM-HIS-CODE-LIST.json). Every row is cut into single things. A thing counts as code ONLY when its engine
door is answered in a Rust door file (comments and tests do not count) AND its database part stands in a real SQL file. The answer is worked out here, never typed.
A name in a comment, on a card, in a demo or in SQL E290 (which only holds card words) is not code.
Exit 0 only when nothing is missing. Writes docs/claude/state/CRM-CODE-MATCH.json."""
import json, re, sys, glob, os
def rd(p): return open(p, encoding='utf-8', errors='ignore').read()
def nocom(t, sql):
    t = re.sub(r'/\*.*?\*/', ' ', t, flags=re.S)
    return re.sub(r'(?m)(^|\s)--.*$', ' ', t) if sql else re.sub(r'(?m)(^|\s)//.*$', ' ', t)
rust = {p: nocom(re.split(r'#\[cfg\(test\)\]\s*mod tests', rd(p))[0], 0) for p in glob.glob('server/rust/*_glue.rs') + glob.glob('server/rust/salesx_core.rs') + glob.glob('server/rust/toolx_core.rs') + ['server/rust/main.rs']}
sqls = {p: nocom(rd(p), 1) for p in glob.glob('docs/cursor-work/sql/*.sql') + glob.glob('sql/*.sql')
        if 'E290' not in p and not os.path.basename(p).startswith(('CHECK', 'DIAG'))}
def door(d):
    return next((p for p, t in rust.items() if '"' + d + '"' in t), None)
def data(n):
    r = re.compile(r'create\s+(?:or\s+replace\s+)?(?:table|function)\s+(?:if\s+not\s+exists\s+)?(?:public\.)?' + re.escape(n) + r'\b', re.I)
    return next((p for p, t in sqls.items() if r.search(t)), None)
src = json.loads(rd('docs/claude/state/CRM-HIS-CODE-LIST.json')); out = []; miss = 0
if len(src['rows']) < 29: print('a row left his list'); sys.exit(2)
for r in src['rows']:
    for t in r['things']:
        lack = [d for d in t['doors'] if not door(d)] + [d for d in t['data'] if not data(d)]
        if not t['doors'] and not t['data'] and not t.get('not_code'): lack = ['no code is named']
        st = 'not software' if t.get('not_code') else ('code' if not lack else 'missing')
        miss += st == 'missing'
        out.append({'row': r['no'], 'his_line': r['words'], 'thing': t['name'], 'state': st, 'lacks': lack, 'why': t.get('not_code', '')})
c = {k: sum(o['state'] == k for o in out) for k in ('code', 'missing', 'not software')}
json.dump({'counts': c, 'things': out}, open('docs/claude/state/CRM-CODE-MATCH.json', 'w'), indent=1, ensure_ascii=False)
print(json.dumps(c))
for o in out:
    if '-v' in sys.argv or o['state'] == 'missing': print(f"{o['state']:8} {o['row']:>2} {o['thing'][:58]:58} {', '.join(o['lacks'])[:90]}")
sys.exit(1 if miss else 0)
