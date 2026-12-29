#!/usr/bin/env python3
"""AW-PACKAGE-TRUTH P10-25 (his 29 Dec 2026 09:06 word: "DEMO KE CODES KA EK EK FRONTEND UI UX GATES KO DO ... DEMO KE CODES KA EK EK LAFZ GATES KO DO").
Writes docs/claude/state/PACKAGE-DEMO-MANIFEST.json: for every approved package demo its SHA-256 AND SHA-512, every visible sentence (word for word),
every style rule selector and every script function name, so the join of the real screens can be matched piece by piece.
--check exits 1 when a demo no longer equals its manifest."""
import hashlib, json, re, sys
DEMOS = {'business': 'docs/claude/awam-demo/AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V2-29DEC.html', 'business_pro': 'docs/claude/awam-demo/AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V2-29DEC.html',
         'business_premium': 'docs/claude/awam-demo/AWAM-BUSINESS-PREMIUM-LIVING-PAGES-DEMO-V1-29DEC.html', 'business_max': 'docs/claude/awam-demo/AWAM-BUSINESS-MAX-GROUP-DEMO-V5-29DEC.html'}
OUT = 'docs/claude/state/PACKAGE-DEMO-MANIFEST.json'
def build():
    m = {}
    for pk, f in DEMOS.items():
        b = open(f, 'rb').read(); t = b.decode('utf-8', 'ignore')
        css = ' '.join(re.findall(r'<style[^>]*>(.*?)</style>', t, re.S))
        js = ' '.join(re.findall(r'<script[^>]*>(.*?)</script>', t, re.S))
        text = re.sub(r'<(script|style)[^>]*>.*?</\1>', ' ', t, flags=re.S)
        words = sorted({re.sub(r'\s+', ' ', x).strip() for x in re.split(r'<[^>]+>', text) if len(re.sub(r'\s+', ' ', x).strip()) > 1})
        strings = sorted({x for x in re.findall(r"'([^'\\\n]{3,200})'|\"([^\"\\\n]{3,200})\"", js) for x in x if x and re.search(r'[A-Za-z]{3}', x) and ' ' in x})
        m[pk] = {'file': f, 'sha256': hashlib.sha256(b).hexdigest(), 'sha512': hashlib.sha512(b).hexdigest(),
                 'sentences': words + strings, 'selectors': sorted({s.strip() for s in re.findall(r'([^{}]+)\{', css) if s.strip() and not s.strip().startswith('@')})[:4000],
                 'functions': sorted(set(re.findall(r'function\s+([A-Za-z_$][\w$]*)', js)) | set(re.findall(r'(?:const|let)\s+([A-Za-z_$][\w$]*)\s*=\s*(?:\([^)]*\)|[A-Za-z_$][\w$]*)\s*=>', js)))}
    return m
m = build()
if '--check' in sys.argv:
    old = json.load(open(OUT))
    bad = [k for k in m if old.get(k, {}).get('sha256') != m[k]['sha256']]
    print('demo manifest: ' + ('SAME' if not bad else 'CHANGED ' + ', '.join(bad))); sys.exit(1 if bad else 0)
json.dump(m, open(OUT, 'w'), indent=0, ensure_ascii=False)
print({k: (len(v['sentences']), len(v['selectors']), len(v['functions'])) for k, v in m.items()})
