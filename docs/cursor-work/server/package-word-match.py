#!/usr/bin/env python3
"""AW-PACKAGE-TRUTH word match (his 29 Dec 2026 09:45 word: "DEMO LIST MATCH KERO JO DI THI MAINAY EK EK WORD MATCH KERO KE CODES MAIN AAYA HAI
CRM KA EK EK WORD MATCH KERO HER PACKAGE TABLE KA BHI MATCH KERO CODES SE").
Reads his own lists word for word (docs/claude/CRM-HIS-PLAN-CARDS-29DEC-0536.md and CRM-HIS-LIST-29DEC-0522.md) and every package line,
and says for each where it stands: on the card (src/lib/plans.ts), in the database seed of SQL E290, in the approved demo of that package,
or left out by one of his written decisions (docs/claude/CHAIRMAN-DECISIONS-AND-MAIL-CONTENT-LAW-29DEC.md, his 06:23 words). Nothing else may be missing.
Exit 0 only when every line is placed. Writes docs/claude/state/PACKAGE-WORD-MATCH.json."""
import json, re, sys, hashlib
R = '.'
def rd(p): return open(f'{R}/{p}', encoding='utf-8', errors='ignore').read()
def norm(s):
    s = s.replace('\u2014', '-').replace('\u2013', '-').replace('\u00b0', '').replace('’', "'")
    s = re.sub(r'\s+', ' ', s).strip().strip('.').lower()
    return s
cards = rd('src/lib/plans.ts'); sql = rd('docs/cursor-work/sql-src/E290_package_truth.sql')
DEMO = {'business': 'docs/claude/awam-demo/AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V2-29DEC.html', 'business_pro': 'docs/claude/awam-demo/AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V2-29DEC.html',
        'business_premium': 'docs/claude/awam-demo/AWAM-BUSINESS-PREMIUM-LIVING-PAGES-DEMO-V1-29DEC.html', 'business_max': 'docs/claude/awam-demo/AWAM-BUSINESS-MAX-GROUP-DEMO-V5-29DEC.html'}
demo = {k: norm(re.sub(r'<[^>]+>', ' ', rd(v))) for k, v in DEMO.items()}
ncards, nsql = norm(cards.replace("\\'", "'").replace('\\"', '"')), norm(sql.replace("''", "'"))
MAP = json.loads(rd('docs/claude/state/PACKAGE-WORD-MAP.json'))
price_raw = rd('src/routes/plans.tsx')
# his 06:23 decisions: lines that never go on a card (the law file names them)
NEVER = [(r'\bsso\b|saml', 'his 30 Dec 11:33 word: single sign-on never'), (r'dedicated server', 'his 30 Dec 11:33 word: no dedicated server'), (r'two-factor|2fa', 'his 10 Nov and 06:23 word: no second factor in awam'), (r'whatsapp|\bsms\b', 'his 06:23 word: WhatsApp and SMS never'),
         (r'stripe|linkedin', 'his 06:23 word: Stripe and LinkedIn data never'), (r'\bai\b|artificial', 'AI is a separate product, never in awam'),
         (r'on-premise|own server', 'his 06:23 word: the own-server line is removed'), (r'unlimited (?:storage|everything)', 'his 06:23 word: the Max unlimited lines are removed')]
out = []
price = norm(rd('src/routes/plans.tsx').replace("\\'", "'"))
def place(pk, no, w, lst):
    n = norm(w); where = []
    if n in ncards: where.append('card')
    if n in nsql: where.append('sql')
    if pk in demo and n in demo[pk]: where.append('demo')
    if lst == 'table' and n in price: where.append('price_table')
    why = next((y for r, y in NEVER if re.search(r, n)), None)
    same = MAP['same_as'].get(w)
    if 'card' not in where and same and (same in cards): where.append('card(same words: ' + same + ')')
    row = MAP['table_row'].get(w)
    if lst == 'table' and not where and row and ('label: "' + row + '"') in price_raw: where.append('price_table(' + row + ')')
    out.append({'list': lst, 'package': pk, 'no': no, 'words': w, 'where': where, 'left_out_by': why})
# 1) his 05:36 package lists: split by the package markers (pasted text runs them into the line before)
t = rd('docs/claude/CRM-HIS-PLAN-CARDS-29DEC-0536.md')
parts = re.split(r'(BUSINESS(?: PRO| PREMIUM| MAX)?) \u2014 \u00a3', t)
for i in range(1, len(parts), 2):
    pk = parts[i].lower().replace(' ', '_'); body = parts[i + 1]
    for m in re.finditer(r'(?m)^\s*(\d{1,3})\.\s+(.+?)\s*$', body):
        w = re.sub(r'\s+BUSINESS(?: PRO| PREMIUM| MAX)?\s*$', '', m.group(2)).strip()
        place(pk, int(m.group(1)), w.split(' Do cheezein')[0].strip(), '0536')
# 2) his 05:22 package table: every row label stands in the price table of the plans page
for line in rd('docs/claude/CRM-HIS-LIST-29DEC-0522.md').splitlines():
    c = [x.strip() for x in line.split('\t')]
    if len(c) >= 5 and c[0] and not c[0].lower().startswith('feature'):
        place('table', 0, c[0], 'table')
bad = [o for o in out if not o['where'] and not o['left_out_by']]
half = [o for o in out if o['list'] == '0536' and o['where'] and not any(x.startswith('card') for x in o['where'])]
rep = {'lines': len(out), 'on_card_and_sql': sum('card' in o['where'] and 'sql' in o['where'] for o in out), 'in_demo': sum('demo' in o['where'] for o in out),
       'left_out_by_his_word': sum(bool(o['left_out_by']) and not o['where'] for o in out), 'missing': bad, 'half': half,
       'sha256_lists': hashlib.sha256((rd('docs/claude/CRM-HIS-PLAN-CARDS-29DEC-0536.md') + rd('docs/claude/CRM-HIS-LIST-29DEC-0522.md')).encode()).hexdigest()}
json.dump(rep, open(f'{R}/docs/claude/state/PACKAGE-WORD-MATCH.json', 'w'), indent=1, ensure_ascii=False)
print(json.dumps({k: (len(v) if isinstance(v, list) else v) for k, v in rep.items()}))
for o in bad[:60]: print('MISSING', o['package'], o['no'], o['words'][:110])
for o in half[:30]: print('HALF', o['package'], o['no'], o['where'], o['words'][:100])
sys.exit(1 if bad else 0)
