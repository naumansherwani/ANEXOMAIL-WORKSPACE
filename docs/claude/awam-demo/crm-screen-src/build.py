import re
#!/usr/bin/env python3
"""Builds the package demos with the CRM screen inside (AW-CRM-SCREEN, his 31 Dec 2026 07:44 and 07:46 words).
The approved files are read and never written; each package gets its own next version."""
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); A = os.path.dirname(D)
css = open(os.path.join(D, 'addon.css')).read(); js = open(os.path.join(D, 'addon.js')).read()
LIVING = "isCrm:()=>{try{return pg==='crm'&&sb==='pipe'}catch(e){return false}},where:()=>{const p=document.querySelector('main.main'),b=document.getElementById('wk');return p&&b?{parent:p,before:b}:null}"
MAX = "isCrm:()=>document.body.dataset.pg==='crm',where:()=>{const v=document.getElementById('view');return v?{parent:v,before:[...v.childNodes].find(n=>n.id!=='crs')||null}:null},plan:()=>({max:'business_max',premium:'business_premium',pro:'business_pro'})[document.body.dataset.plan]"
# the demo opens on the CRM page; every other page of the approved demo stays one press away
# Business Pro: the hour chosen in the demo bar also reaches the CRM page (the approved V6 paints it only on its dashboard)
HOUR = "\ndocument.addEventListener('click',e=>{if(e.target.closest('[data-hr],#mon'))setTimeout(()=>{const p=PH();document.body.dataset.t=p;document.body.classList.toggle('dk',p==='eve'||p==='night');demoB()},0)});\n"
OPEN = "\nsetTimeout(()=>{const x=document.querySelector('[data-f=\"page:crm\"]');if(x)x.click();else if(typeof go==='function')go('crm')},60);\n"
TITLES = dict(business='Business CRM screen', business_pro='Business Pro CRM screen', business_premium='Business Premium CRM screen', business_max='Business Max CRM screen')
JOBS = [
 ('AWAM-BUSINESS-LIVING-PAGES-DEMO-V3-30DEC.html', 'AWAM-BUSINESS-LIVING-PAGES-DEMO-V4-CRM-31DEC.html', 'business', LIVING),
 ('AWAM-BUSINESS-PRO-DAY-NIGHT-DEMO-V6-30DEC.html', 'AWAM-BUSINESS-PRO-DAY-NIGHT-DEMO-V7-CRM-31DEC.html', 'business_pro', LIVING),
 ('AWAM-BUSINESS-PREMIUM-LIVING-PAGES-DEMO-V2-30DEC.html', 'AWAM-BUSINESS-PREMIUM-LIVING-PAGES-DEMO-V3-CRM-31DEC.html', 'business_premium', LIVING),
 ('AWAM-BUSINESS-MAX-GROUP-DEMO-V5-29DEC.html', 'AWAM-BUSINESS-MAX-GROUP-DEMO-V6-CRM-31DEC.html', 'business_max', MAX),
]
from palette import paint, check, colours, LIGHT
check()
# three.js r128 stands inside the file: a demo never names an outside host
THREE = open(os.path.join(D, 'three.min.js'), encoding='utf-8').read()
USED = {}
for src, out, pkg, host in JOBS:
    s = open(os.path.join(A, src), encoding='utf-8').read()
    s = re.sub(r'<title>[^<]*</title>', '<title>%s</title>' % TITLES[pkg], s, count=1)   # only the name of the browser tab
    three = '<script>' + THREE + '</script>\n'
    add = ('\n<!-- AW-CRM-SCREEN add-on: built from crm-screen-src by build.py; everything above is the approved demo, unchanged -->\n'
           '<style id="crs-css">\n' + paint(css, pkg) + (LIGHT if pkg == 'business_pro' else '') + '</style>\n' + three +
           '<script>window.CRS={pkg:%r,%s%s};</script>\n<script>\n%s</script>\n' % (pkg, "hour:()=>SUN,dark:()=>document.body.classList.contains('dk')," if pkg == 'business_pro' else '', host, paint(js, pkg) + (HOUR if pkg == 'business_pro' else '') + OPEN))
    USED[pkg] = colours(add.replace(THREE, ''))
    open(os.path.join(A, out), 'w', encoding='utf-8').write(s + add)
    print(out, len(s + add))
ks = list(USED)
for x in range(4):
    for y in range(x + 1, 4):
        same = USED[ks[x]] & USED[ks[y]]
        print(ks[x], ks[y], 'same colours:', sorted(same))
        assert not same
