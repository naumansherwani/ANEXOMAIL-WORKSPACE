"""His 31 Dec 2026 08:03 word: "HER PACKAGE KA APNA COLOUR HOGA KISI DUSRAY KA EK BHI COLOUR MATCH NAHI HOGA".
One row = one job on the CRM screen; four columns = four packages. No value stands in two columns (check() refuses it). Pure white is the only shared value.
Business Max: its night blue and gold. Business: steel navy with violet, the colour of CRM in its own sidebar. Business Pro: slate at night, white by day, orange.
Business Premium: charcoal and copper, no blue at all."""
import re
PK = ('business_max', 'business', 'business_pro', 'business_premium')
ROWS = '''
#060b19 #0c1020 #0e1420 #0b0908
#040814 #0a0d1c #0c121d #0d0b0a
#0b1630 #171a33 #17202f #191513
#0f2347 #22254a #212c3e #2a211c
140,170,220 168,152,235 196,190,178 230,170,140
#e8eef9 #edeafb #f1f0ec #f6ece6
#a9bad6 #b9b3dc #bcc0c4 #cdb8ac
#7d90b3 #8f88bd #8d949c #a08b7f
#2f6fd0 #6d4fd1 #b4530e #b85a3c
#5fa8ff #a08bff #f59a45 #e58a68
#9ccbff #cabdff #ffc78f #f3b79d
#b35ce0 #c45fd0 #d97b2a #c98f7a
#4ade80 #5fe0a0 #7fd36b #8fd3a4
#20c997 #2fd0ab #55c06a #6fbf8a
#22a35a #2bab6e #3f9e45 #5c9e70
#0b6b55 #106e63 #2c6a35 #3b6b4c
#b4ffe0 #c2ffe9 #d2f7c4 #cdf0d8
#ffaa46 #ffb648 #ffb02e #f0a860
#ffe1b0 #ffe6ba #ffe9b8 #f9dcbc
#8a4b00 #855004 #7d4a02 #7c4720
#f87171 #fb7a93 #f0705c #e8675f
#7a1d1d #7d1f35 #782417 #6f1f1b
#ffc0c0 #ffc6d2 #fbc5bb #f6bdb6
#f5c76b #ffd27a #ffcf5a #ecb873
#132a58 #2b2c5c #2a374c #3a251c
#0b1430 #14142e #131b29 #1c1310
#1c2a55 #2d2a5a #2a3548 #3b261d
#3a3f8f #4c3a94 #5a4632 #5c2f22
#7c8fd6 #9384dc #c9a27a #c4896f
#cfe6ff #e0d9ff #ffe8cd #ffe3d2
#f5a26b #f7a57c #f7ab63 #ef9d74
#ff8a5b #ff8f73 #ff9148 #f2845a
0x5fa8ff 0xa08bff 0xf59a45 0xe58a68
0x8fb4ff 0xb9acff 0xffe0bd 0xffcdb4
0xf5c76b 0xffd27a 0xffcf5a 0xecb873
0x6b4a10 0x6e4d18 0x704f08 0x66451f
11,22,48 23,24,48 22,30,44 33,25,21
2,5,12 6,5,14 7,9,13 8,5,4
245,199,107 255,210,122 255,207,90 236,184,115
255,170,70 255,182,72 255,176,46 240,168,96
32,201,151 47,208,171 85,192,106 111,191,138
47,111,208 109,79,209 180,83,14 184,90,60
74,222,128 95,224,160 127,211,107 143,211,164
95,168,255 160,139,255 245,154,69 229,138,104
#8a5a00 #875806 #7f5200 #7a4a22
#c98a1b #cf9426 #c78a24 #c98d4a
#e0685e #e86f86 #dd6553 #d9625a
#04210f #06240f #0a2408 #0c2214
'''
T = [r.split() for r in ROWS.strip().splitlines()]
# the day look belongs to Business Pro alone
LIGHT = ".crs.light{--c-bg:#f7f8fa;--c-deep:#f3f6fa;--c-pan:#ffffff;--c-pan2:#eef4fb;--c-ln:rgba(20,38,60,.12);--c-ln2:rgba(20,38,60,.24);--c-fg:#14263c;--c-mu:#4a5d75;--c-fa:#66788f;--c-ice:#1d5bc0;--c-sky:#1d5bc0;--c-pri:#1d5bc0;--c-gold:#b26a05}\nbody[data-t=eve] .crs{--c-deep:#241a31;--c-pan:#33233f;--c-pan2:#432f4d;--c-ln:rgba(236,205,214,.16);--c-ln2:rgba(236,205,214,.3);--c-mu:#d3c2cf;--c-fa:#a893a8}\nbody[data-t=eve] .crs .k-dockbar{background:rgba(51,35,63,.92)}\n.crs.light .k-dockbar{background:rgba(255,255,255,.92);color:#14263c;border-color:#f08a3e}\n.crs.light .k-dockbar span{color:#4a5d75}\n.crs.light .k-dockbar kbd{background:#eef4fb;color:#1d5bc0}\n"
def norm(v): return ','.join(str(int(v[-6:][i:i+2], 16)) for i in (0, 2, 4)) if ',' not in v else v
def check():
    seen = {}
    for r in T:
        assert len(r) == 4, r
        for p, v in zip(PK, r):
            n = norm(v)
            assert seen.setdefault(n, p) == p, f'{v} stands in {seen[n]} and {p}'
def paint(text, pkg):
    i = PK.index(pkg)
    m = {r[0].lower(): r[i] for r in T}
    return re.sub('|'.join(re.escape(k) + r'(?![0-9a-fA-F])' for k in sorted(m, key=len, reverse=True)), lambda x: m[x.group(0).lower()], text, flags=re.I)
def colours(text):
    """every colour of a text as r,g,b, white left out"""
    out = {norm(h) for h in re.findall(r'(?:#|0x)([0-9a-fA-F]{6})\b', text)}
    out |= {','.join(m.replace(' ', '').split(',')[:3]) for m in re.findall(r'rgba?\((\d+ ?, ?\d+ ?, ?\d+)', text)}
    return out - {'255,255,255', '0,0,0'}
